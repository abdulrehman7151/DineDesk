# Terraform — AWS EC2 host for DineDesk DevOps

Provisions one Ubuntu 26.04 `m7i-flex.large` EC2 instance (2 vCPU, 8 GB RAM,
30 GB gp3) with its own VPC, public subnet, internet gateway and a security
group opening 22 (SSH), 80, 3000 (app), 8080 (Jenkins), 9000 (SonarQube),
9090 (Prometheus, if run on the host), 9100 (Node Exporter) and 30000–32767
(Kubernetes NodePort range — DineDesk 30000, Prometheus 30091, Grafana 30001).

## Prerequisites

- AWS account created by you; an IAM user with EC2/VPC permissions.
- Credentials set as environment variables (PowerShell on Windows):
  ```powershell
  $env:AWS_ACCESS_KEY_ID = "<your-access-key-id>"
  $env:AWS_SECRET_ACCESS_KEY = "<your-secret-access-key>"
  $env:AWS_DEFAULT_REGION = "us-east-1"
  ```
  Or `aws configure` — never paste keys into a `.tf` file.
- An EC2 key pair in `us-east-1` (AWS Console → EC2 → Key Pairs → Create).
  Download the `.pem` once and keep it private.
- Terraform >= 1.5 installed on Windows (`choco install terraform` or the
  official installer).

## Commands (run in Windows Terminal, from `terraform/`)

```powershell
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply        # type yes — note the public_ip output
terraform output public_ip
terraform destroy      # run after the demo to stop all charges
```

## After apply

Copy the `public_ip` output into `../ansible/inventory.ini` (see
`ansible/inventory.ini.example`) and into the demo URLs in
`terraform output demo_urls`.
