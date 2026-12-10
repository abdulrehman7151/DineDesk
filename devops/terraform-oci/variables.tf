variable "tenancy_ocid" {
  description = "OCID of your Oracle Cloud tenancy — Profile menu (top right) > Tenancy: <name>, or the ~/.oci/config value. Copy it from the console, never invent one."
  type        = string
}

variable "user_ocid" {
  description = "OCID of your IAM user — Profile > User Settings. Same value as in ~/.oci/config."
  type        = string
}

variable "fingerprint" {
  description = "Fingerprint of the API key you generated in Profile > API Keys (see docs/ORACLE-SETUP.md). Format: aa:bb:cc:… (32 hex pairs)."
  type        = string
}

variable "private_key_path" {
  description = "Local path to the OCI API private key (.pem) you downloaded when creating the API key — e.g. C:/Users/<you>/.oci/oci-api-key.pem on Windows. The file itself is never committed."
  type        = string
}

variable "region" {
  description = "OCI region. Default ap-mumbai-1 (Mumbai, closest to Pakistan). If Ampere Always Free is out of capacity there, try the fallback order in docs/ORACLE-SETUP.md: ap-hyderabad-1, ap-singapore-1, us-ashburn-1."
  type        = string
  default     = "ap-mumbai-1"
}

variable "compartment_ocid" {
  description = "OCID of the compartment the resources go into — Identity & Security > Compartments > click the compartment name. Use the tenancy OCID (root compartment) if you did not create a separate one."
  type        = string
}

variable "ssh_public_key_path" {
  description = "Local path to the SSH public key (.pub) for the instance — e.g. C:/Users/<you>/.ssh/dinedesk-devops-key.pub. Generate with ssh-keygen on Windows; keep the private key (.pem / no extension) private."
  type        = string
}

variable "ssh_private_key_path" {
  description = "Local path to the SSH private key for Ansible/SSH — e.g. C:/Users/<you>/.ssh/dinedesk-devops-key. Only used by you/Ansible, not by Terraform itself."
  type        = string
  default     = ""
}

variable "project" {
  description = "Name prefix for all OCI resources"
  type        = string
  default     = "dinedesk-devops"
}

variable "my_ip" {
  description = "Your public IP in CIDR form for the SSH rule, e.g. 1.2.3.4/32. Use 0.0.0.0/0 only for a short demo."
  type        = string
  default     = "0.0.0.0/0"
}
