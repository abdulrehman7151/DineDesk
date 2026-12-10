# Ansible — Minikube host configuration

Configures the Terraform AWS host (EC2 `m7i-flex.large`, Ubuntu 26.04,
user `ubuntu`): Docker, kubectl, Minikube, Java 21,
Jenkins, Node.js 20, Trivy, headless Chrome (Selenium) and SonarQube
(in Docker). Idempotent — safe to re-run.

> **Same playbook on OCI:** `site.yml` also works unchanged on the
> Oracle appendix host — it targets Ubuntu 26.04 with user `ubuntu`,
> which is exactly what the OCI image provides. Only the inventory
> changes: put the public IP from `terraform-oci` output into
> `inventory.ini` (see `inventory.ini.example`).

## Run (from Windows — use WSL, Git Bash, or an Ansible install)

```powershell
# 1. Copy the inventory template and fill in the Terraform public IP
Copy-Item inventory.ini.example inventory.ini
# edit inventory.ini: replace <OCI-PUBLIC-IP> and the private key path

# 2. Check connectivity
ansible -i inventory.ini minikube -m ping

# 3. Run the playbook
ansible-playbook -i inventory.ini site.yml
```

The `community.docker` collection is used for the SonarQube container:
`ansible-galaxy collection install community.docker` (only needed once;
the playbook tolerates the SonarQube step failing if the collection is
missing — Jenkins + Minikube still come up).

## Verify on the AWS host (SSH)

```bash
docker --version && kubectl version --client && minikube status
sudo systemctl status jenkins --no-pager | head -5
curl -s http://localhost:9000 | head -c 200   # SonarQube login page
minikube ip
```

## What Minikube gets

`minikube start --driver=docker --cpus=2 --memory=4096 --disk-size=30g`
with `ingress` and `metrics-server` addons enabled. (The host is a
2-vCPU / 8 GB `m7i-flex.large`, so Minikube gets 2 CPUs and 4 GB, leaving
~4 GB for Jenkins + SonarQube.) The Jenkins user gets a
copy of the kubeconfig so the pipeline can `kubectl apply` without sudo.
