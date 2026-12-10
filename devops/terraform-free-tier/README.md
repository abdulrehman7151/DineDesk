# Terraform — AWS Free Tier host for DineDesk DevOps (t3.micro)

Provisions one Ubuntu 26.04 `t3.micro` EC2 instance (2 vCPU, **1 GB RAM**,
30 GB gp3) with its own VPC, public subnet, internet gateway and the same
security group as `terraform/` — 22 (SSH), 80, 3000 (app), 8080 (Jenkins),
9000 (SonarQube — not used in this variant), 9090 (Prometheus, if run on
the host), 9100 (Node Exporter) and 30000–32767 (Kubernetes NodePort range
— DineDesk 30000, Prometheus 30091, Grafana 30001).

This is a copy of `terraform/` with only one change: instance type
`m7i-flex.large` → `t3.micro` (disk stays 30 GB). VPC, subnet, security
group, AMI lookup, variables and outputs are identical. The standard
`m7i-flex.large` version in `terraform/` is the primary path.

## ⚠️ Free Tier limits — read before you apply

- **750 hours/month of t3.micro, for 12 months** from the date the AWS
  account was created. 750 h = **one** t3.micro running 24×7 for a month.
  A second instance, or a bigger instance type, is billed at on-demand
  rates.
- **30 GB of EBS (gp3/gp2) per month** in the Free Tier. This variant
  provisions exactly 30 GB. Do not add a second volume.
- **After 12 months the Free Tier ends** and the same instance costs
  ~$0.0104/hour (~$7.60/month). Destroy it after the demo either way.
- **1 GB RAM is not enough to run everything at once.** Jenkins +
  Minikube + SonarQube + MySQL + DineDesk together need ~4–16 GB. This
  variant runs the services **sequentially, never together** — see
  `docs/FREE-TIER.md` for the exact start/stop order. If you start
  everything at once the Linux OOM killer will kill MySQL or Jenkins
  mid-demo.

## Prerequisites

Same as `terraform/README.md`: AWS account created by you, IAM user with
EC2/VPC permissions, credentials as environment variables (never in a
`.tf` file), an EC2 key pair in `us-east-1`, Terraform >= 1.5 on Windows.

## Commands (run in Windows Terminal, from `terraform-free-tier/`)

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
`ansible/inventory.ini.example`) and run the **free-tier** playbook —
not `site.yml`:

```powershell
ansible-playbook -i inventory.ini site-free-tier.yml
```

See `docs/FREE-TIER.md` for what the playbook installs and what it
deliberately leaves out (no SonarQube container).
