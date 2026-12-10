# Terraform — Oracle Cloud Always Free host for DineDesk DevOps

Provisions one **Always Free** Ampere A1 Flex instance — **4 OCPU, 24 GB RAM,
200 GB boot volume, Ubuntu 26.04** — with its own VCN (`10.0.0.0/16`),
public subnet, internet gateway and a security list opening 22 (SSH), 80,
3000 (app), 8080 (Jenkins), 9000 (SonarQube), 9090 (Prometheus, if run on
the host), 9100 (Node Exporter), 30001 (Grafana NodePort) and 30000–32767
(Kubernetes NodePort range — DineDesk 30000, Prometheus 30091, Grafana 30001).

This is the **Oracle appendix** path — the live host for this run is the
AWS `m7i-flex.large` in `terraform/` (Ubuntu 26.04, `us-east-1`). The OCI
version is kept as an alternative — see `docs/ARCHITECTURE.md`.

> **Cost: $0.** The A1 Flex shape at 4 OCPU / 24 GB and a 200 GB boot volume
> are inside the Always Free allowance, so there is no hourly charge while
> you stay inside it. Do **not** create a second Always Free A1 instance in
> the same tenancy — the free allowance is 4 OCPU / 24 GB **in total**.
> `terraform destroy` after the demo anyway, so nothing is left running.

## Prerequisites (do these first — `docs/ORACLE-SETUP.md`)

1. Oracle Cloud account created by you (email + phone OTP + card for
   verification — an assistant cannot create it for you).
2. An API key: Profile > API Keys > Add API Key — download the private key
   (`.pem`) once and keep it in `C:\Users\<you>\.oci\oci-api-key.pem`.
   Note its **fingerprint**.
3. Your **tenancy OCID**, **user OCID** and **compartment OCID** copied
   from the console (where exactly: `docs/ORACLE-SETUP.md`).
4. An SSH key pair on Windows (`ssh-keygen -t rsa -b 2048 -f
   C:\Users\<you>\.ssh\dinedesk-devops-key`) — public key `.pub` goes to
   Terraform, private key stays with you.
5. Terraform >= 1.5 installed on Windows (`choco install terraform` or
   the official MSI installer).
6. Your home region chosen in the console **before** you run Terraform —
   the region in `terraform.tfvars` must match it, because Always Free
   capacity is per home region (see the capacity warning below).

## Commands (run in Windows Terminal, from `terraform-oci/`)

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your OCIDs, fingerprint, key paths, region
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply        # type yes — note the public_ip output
terraform output public_ip
terraform output demo_urls
terraform destroy      # run after the demo
```

No credentials are exported as environment variables for OCI — the
provider reads them from `terraform.tfvars` (tenancy/user/fingerprint/
private key path). Never paste an OCID or key into a `.tf` file, and never
commit `terraform.tfvars` or any `.pem` — see `.gitignore`.

## Capacity warning — Ampere Always Free is often full

`VM.Standard.A1.Flex` in the free tier is heavily used, and `terraform
apply` can fail with an **"Out of host capacity"** error even though the
shape is free. That is not a bug in this code. If it happens:

1. Retry the same `terraform apply` a few times, at a different time of
   day — capacity frees up as other free instances are deleted.
2. If it still fails, switch region. Fallback order (change only the
   `region` value in `terraform.tfvars` — the image is looked up per
   region, no code change needed):
   1. `ap-mumbai-1` (Mumbai — default, closest to Pakistan)
   2. `ap-hyderabad-1` (Hyderabad)
   3. `ap-singapore-1` (Singapore)
   4. `us-ashburn-1` (US East — usually the most free capacity)
3. Note: your **home region is fixed when you create the account** and
   cannot be changed afterwards. Always Free A1 capacity is checked in
   the region you run Terraform in, but if your home region is not one of
   the four above, pick the closest one of them and use it consistently
   in `terraform.tfvars` and in the console.

## After apply

Copy the `public_ip` output into `../ansible/inventory.ini` (see
`ansible/inventory.ini.example` — host `devops-host`, user `ubuntu`) and
into the demo URLs from `terraform output demo_urls`.
