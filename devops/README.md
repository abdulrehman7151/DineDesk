# DevOps Semester Project — DineDesk (3-Tier Application)

**Author:** Abdul Rehman (solo project)
**University:** COMSATS University — BSCS
**Deadline:** 11 December 2026
**App:** [DineDesk](https://github.com/abdulrehman7151/DineDesk.git) — restaurant management
(Next.js 16 + React 19 frontend, Next.js Server Actions + Prisma backend, MySQL database)
**Source code used as-is:** `~/workspace/dinedesk/` — this project adds only DevOps files.
It does **not** modify DineDesk application code, except the small Selenium-tested patch
described in `selenium/README.md` (no app-code change is required to run the tests).

## What this delivers (instructor requirements → where)

| Requirement | Implemented in |
|---|---|
| Full CI/CD pipeline | `Jenkinsfile` (checkout → build → test → SonarQube → Trivy → Docker push → deploy → Selenium → smoke test) |
| 3-tier application | DineDesk: Tier 1 Next.js UI (`app/`, `components/`), Tier 2 API/logic (Server Actions in `actions/`, `services/`, `lib/`), Tier 3 MySQL (`prisma/schema.prisma`) — see `docs/ARCHITECTURE.md` |
| Automation, not manual — including deployment | Jenkins deploys to Minikube with `kubectl`; no manual `kubectl apply` in the pipeline |
| Automated testing | `npm run lint`, `next build`, Selenium smoke tests in `selenium/` run from Jenkins |
| Minikube configured with Ansible | `ansible/site.yml` installs Docker, kubectl, Minikube, Jenkins, Java 21, Chrome and starts Minikube |
| Selenium on a small patch | `selenium/test_dinedesk_smoke.py` — homepage, sign-in page, guest QR/menu route |
| Jenkins, Git, Docker, Kubernetes | `Jenkinsfile`, GitHub repo, `docker/Dockerfile`, `k8s/` |
| Grafana, Prometheus | `monitoring/` (Prometheus + Grafana on Minikube, dashboard JSON included) |
| Terraform | `terraform/` provisions the AWS host (`m7i-flex.large`, Ubuntu 26.04, us-east-1); the Oracle Cloud Always Free version is kept in `terraform-oci/` as an appendix |
| Ansible | `ansible/` configures that host |
| SonarQube + Trivy (bonus / security) | SonarQube stage + Trivy filesystem + image scans in `Jenkinsfile` |

## Architecture in one line

```
GitHub push → Jenkins (AWS EC2 m7i-flex.large) → build + test → SonarQube + Trivy → Docker image
→ Minikube (AWS host, via Ansible) → MySQL Pod + DineDesk Pods (NodePort 30000)
→ Prometheus scrapes metrics → Grafana dashboard → Selenium verifies the live app
```

## 🆓 Free Tier variant (AWS t3.micro — $0, 1 GB RAM)

If the host must be inside the **AWS Free Tier**, use the lightweight
variant instead of the standard `m7i-flex.large` setup above:

- **Provision:** `terraform-free-tier/` — same VPC/security group as
  `terraform/`, but `t3.micro` (2 vCPU, 1 GB RAM), 30 GB gp3.
  Free Tier = 750 h/month for 12 months (one instance), 30 GB EBS.
- **Setup:** `ansible/site-free-tier.yml` — Docker, kubectl, Minikube
  (`--cpus=1 --memory=700 --disk-size=10g`), Jenkins capped at 512 MB
  heap, 2 GB swap, **no SonarQube container**.
- **Deploy:** `k8s/free-tier/` — MySQL with
  `--innodb-buffer-pool-size=128M`, DineDesk 1 replica with
  `NODE_OPTIONS=--max-old-space-size=256`.
- **Full guide:** `docs/FREE-TIER.md` — what fits on 1 GB, what was
  dropped (SonarQube local container → Trivy only; Jenkins deploy stage
  done manually after Jenkins stops), and the exact sequential run
  order. **Jenkins and Minikube must never run at the same time on
  1 GB** — they need ~1.3 GB together and the OOM killer will end the
  demo. The standard `m7i-flex.large` files are the primary path;
  this is an extra variant.

## Prerequisites (on your Windows machine)

- Windows 10/11, Windows Terminal / PowerShell, Git for Windows, VS Code
- The live host: an AWS EC2 `m7i-flex.large` (2 vCPU, 8 GB RAM, 30 GB gp3,
  Ubuntu 26.04, `us-east-1`) created by a friend on his AWS account, with
  the ports in `terraform/` open and the public IP + `.pem` key shared
  with you. `terraform/` is the spec it was built to — see
  `docs/STEP-BY-STEP.md` Step 2 for the live-run note (do not run
  `terraform apply` blindly or you will create a second, billed instance).
  The Oracle Cloud Always Free version is kept in `terraform-oci/` as an
  appendix (`docs/ORACLE-SETUP.md`).
- GitHub account with access to `https://github.com/abdulrehman7151/DineDesk.git`
- Docker Hub account (or use GitHub Container Registry — see `Jenkinsfile` notes)
- The `.pem` private key from the friend (kept private, never committed)

> **Cost: ~$4.76 for 2 days.** The host is `m7i-flex.large`, Linux
> on-demand, `us-east-1`: $0.0958/hour + 30 GB gp3 ≈ $2.38/day. Run
> `terraform destroy` (or terminate the instance in the EC2 console)
> right after the demo, so nothing keeps charging — left running it is
> ~$70/month.

## Quick start (full detail: `docs/STEP-BY-STEP.md`)

```powershell
# 1. Windows Terminal — clone the app repo and copy this DevOps folder in
git clone https://github.com/abdulrehman7151/DineDesk.git
# copy devops-dinedesk/ into the repo root (terraform/, ansible/, k8s/, etc.)
#    OR keep it alongside and point Jenkins at both — see docs/STEP-BY-STEP.md Step 1.

# 2. The host is already created (friend's AWS account, to the spec in
#    terraform/). Record its public IP — do NOT run `terraform apply`
#    here or you will create a second instance (see STEP-BY-STEP Step 2).
#    To reproduce it from scratch instead: cd terraform && terraform
#    init && terraform plan && terraform apply  # note public_ip

# 3. Configure it (from Windows, using WSL or Git Bash for ansible)
cd ansible
ansible-playbook -i inventory.ini site.yml

# 4. Jenkins does the rest: open http://<AWS-IP>:8080, create the
#    pipeline job from Jenkinsfile, push a commit, watch it go green.
```

## 10-minute demo script

1. Show `docs/ARCHITECTURE.md` diagram + this README table (1 min).
2. Show the AWS EC2 console: instance `m7i-flex.large` Running, Ubuntu 26.04, public IP visible (1 min).
3. Show Jenkins pipeline run: green stages incl. SonarQube + Trivy (3 min).
4. Open DineDesk live at `http://<AWS-IP>:30000` — homepage, Sign in page,
   guest menu route (2 min).
5. Show `kubectl get pods,svc` + Grafana dashboard + Prometheus targets (2 min).
6. Show Selenium `pytest` output: 3 passed (1 min).

## Screenshots

Every step that needs a **Windows** screenshot is listed, in order, in
`docs/SCREENSHOT-CHECKLIST.md` (24 screenshots, `01-…` to `24-…`).
Take them on Windows (Windows Terminal / Chrome on Windows) — **not macOS**.

## Secrets

**No secrets, keys or passwords are in this repo.** Every credential is a
placeholder (OCI OCIDs / fingerprint as `ocid1.…PLACEHOLDER`, Jenkins
credentials IDs, Kubernetes Secrets created from `kubectl create secret` /
Jenkins credentials at deploy time). Never commit a `.pem`, `.env` or
`terraform.tfvars` file — see `.gitignore`. Required environment variables
are listed in `docs/STEP-BY-STEP.md` Step 0 and in
`k8s/dinedesk-secret.yaml` (template only).

## Repo layout

```
terraform/     AWS EC2 host, VPC, security group (Terraform) — PRIMARY (m7i-flex.large, Ubuntu 26.04)
terraform-oci/ OCI Always Free host (VCN, security list, Ampere A1 Flex) — appendix
terraform-free-tier/ AWS Free Tier host (t3.micro, 30 GB) — Free Tier variant
ansible/       Minikube + Jenkins + Docker + tools on the AWS host (Ansible)
               + site-free-tier.yml (t3.micro: 700 MB Minikube, 512 MB Jenkins, no SonarQube)
docker/        Multi-stage Dockerfile + docker-compose.yml (local test)
k8s/           MySQL + DineDesk manifests for Minikube (Kubernetes)
               + free-tier/ (slimmed MySQL/DineDesk for 1 GB RAM)
Jenkinsfile    Declarative CI/CD pipeline
sonar-project.properties   SonarQube project settings
selenium/      Python + Selenium + pytest smoke tests (small patch)
monitoring/    Prometheus config + Grafana manifests + dashboard JSON
scripts/       Helper scripts (deploy, smoke test, cleanup)
docs/          ARCHITECTURE.md, STEP-BY-STEP.md, SCREENSHOT-CHECKLIST.md, ORACLE-SETUP.md, FREE-TIER.md
```
