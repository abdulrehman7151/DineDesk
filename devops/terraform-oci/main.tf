terraform {
  required_version = ">= 1.5.0"
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 5.0"
    }
  }
}

provider "oci" {
  tenancy_ocid     = var.tenancy_ocid
  user_ocid        = var.user_ocid
  fingerprint      = var.fingerprint
  private_key_path = var.private_key_path
  region           = var.region
  # Credentials come from variables / terraform.tfvars — never hard-code
  # an OCID, fingerprint or key in a .tf file. The private API key file
  # itself stays outside the repo (see README.md and docs/ORACLE-SETUP.md).
}

# Availability domain (first AD in the compartment's region)
data "oci_identity_availability_domain" "ad1" {
  compartment_id = var.tenancy_ocid
  ad_number      = 1
}

# Latest Canonical Ubuntu 26.04 image for this region + shape.
# No image OCID is hard-coded: the lookup runs in whatever region
# var.region points at, so switching region (see the capacity fallback
# in docs/ORACLE-SETUP.md) needs no code change.
data "oci_core_images" "ubuntu" {
  compartment_id           = var.compartment_ocid
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "26.04"
  shape                    = "VM.Standard.A1.Flex"
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

resource "oci_core_vcn" "main" {
  compartment_id = var.compartment_ocid
  cidr_blocks    = ["10.0.0.0/16"]
  display_name   = "${var.project}-vcn"
  dns_label      = "dinedesk"
}

resource "oci_core_internet_gateway" "main" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.project}-igw"
  enabled        = true
}

resource "oci_core_route_table" "public" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.project}-public-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.main.id
  }
}

resource "oci_core_security_list" "host" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.project}-sl"

  # Egress: all outbound (apt, Docker Hub, GitHub, npm, Google Fonts)
  egress_security_rules {
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "all"
    stateless        = false
  }

  # Ingress: SSH (restrict to your IP in production)
  ingress_security_rules {
    source   = var.my_ip
    protocol = "6" # TCP
    tcp_options {
      min = 22
      max = 22
    }
  }

  # Ingress: HTTP
  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "6"
    tcp_options {
      min = 80
      max = 80
    }
  }

  # Ingress: DineDesk (Docker / direct)
  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "6"
    tcp_options {
      min = 3000
      max = 3000
    }
  }

  # Ingress: Jenkins
  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "6"
    tcp_options {
      min = 8080
      max = 8080
    }
  }

  # Ingress: SonarQube
  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "6"
    tcp_options {
      min = 9000
      max = 9000
    }
  }

  # Ingress: Prometheus (host, if run on the host)
  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "6"
    tcp_options {
      min = 9090
      max = 9090
    }
  }

  # Ingress: Node Exporter
  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "6"
    tcp_options {
      min = 9100
      max = 9100
    }
  }

  # Ingress: Grafana (Kubernetes NodePort)
  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "6"
    tcp_options {
      min = 30001
      max = 30001
    }
  }

  # Ingress: Kubernetes NodePort range (DineDesk is 30000, Prometheus 30091)
  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "6"
    tcp_options {
      min = 30000
      max = 32767
    }
  }
}

resource "oci_core_subnet" "public" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.main.id
  cidr_block                 = "10.0.1.0/24"
  display_name               = "${var.project}-public-subnet"
  dns_label                  = "public"
  route_table_id             = oci_core_route_table.public.id
  security_list_ids          = [oci_core_security_list.host.id]
  prohibit_public_ip_on_subnet = false
}

resource "oci_core_instance" "devops_host" {
  compartment_id      = var.compartment_ocid
  availability_domain = data.oci_identity_availability_domain.ad1.name
  display_name        = "dinedesk-devops"
  shape               = "VM.Standard.A1.Flex"

  # Always Free allowance is 4 OCPU / 24 GB RAM per tenancy in total —
  # this instance uses the whole allowance, so do not create a second
  # Always Free A1 instance in the same tenancy while this one exists.
  shape_config {
    ocpus         = 4
    memory_in_gbs = 24
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.public.id
    assign_public_ip = true
    display_name     = "dinedesk-devops-vnic"
    hostname_label   = "dinedesk-devops"
  }

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.ubuntu.images[0].id
    boot_volume_size_in_gbs = 200 # Always Free allows up to 200 GB total
  }

  metadata = {
    ssh_authorized_keys = file(var.ssh_public_key_path)
  }

  # Keep the instance if the image lookup resolves to a newer build;
  # Terraform would otherwise propose a replacement on every apply.
  lifecycle {
    ignore_changes = [source_details[0].source_id]
  }
}
