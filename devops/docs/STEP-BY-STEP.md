# Step-by-Step Guide — DineDesk DevOps on AWS EC2 (Windows only)

> **🆓 FREE TIER variant (AWS t3.micro, 1 GB RAM):** if you are using the
> Free Tier instead of the standard AWS `m7i-flex.large` setup, read
> `docs/FREE-TIER.md` first and use `terraform-free-tier/` instead of
> `terraform/`, `ansible/site-free-tier.yml` instead of
> `ansible/site.yml`, and `k8s/free-tier/` instead of the standard
> MySQL/DineDesk manifests.
> The 1 GB machine runs Jenkins and Minikube **sequentially, never
> together** — Phase 1 Jenkins (Minikube stopped) → Phase 2 Minikube
> (Jenkins stopped) — and the SonarQube container is dropped (Trivy
> only). Screenshots stay the same 24, with the Free Tier changes noted
> at the top of `docs/SCREENSHOT-CHECKLIST.md`.

**Author:** Abdul Rehman (solo) · **Deadline:** 11 December 2026
**Host (primary):** AWS EC2 `m7i-flex.large` — 2 vCPU, 8 GB RAM, 30 GB gp3,
Ubuntu 26.04 LTS, region `us-east-1`, username `ubuntu`. The server was
created by a friend on his AWS account to the spec in `terraform/` — see
the live-run note in Step 2. The Oracle Cloud Always Free version is kept
in `terraform-oci/` as an appendix (`docs/ORACLE-SETUP.md`).

**Rule for every screenshot:** take it on **Windows** — Windows Terminal /
PowerShell, Chrome on Windows, VS Code on Windows. Use `Win + Shift + S`
or the Snipping Tool. **Do not screenshot macOS** — the examiner expects
Windows. Save each shot with the filename in `SCREENSHOT-CHECKLIST.md`.

**Time budget:** ~4 hours from the moment the server IP + `.pem` key
arrive (see Step 0). Do Steps 0–3 as soon as the server is up; Steps 4–8
on demo day if needed.

---

## Step 0 — Get the server from your friend (waiting time, then ~10 min)

The server is created by a friend on his AWS account — you do not need an
AWS account of your own for this run. Ask him for (see the message in the
project chat): `m7i-flex.large`, Ubuntu 26.04 LTS, `us-east-1`, 30 GB gp3,
public IP enabled, ports 22, 80, 3000, 8080, 9000, 9090, 9100, 30001 and
30000–32767 open. He sends back:

1. **Public IP** of the instance.
2. **The `.pem` private key file** (username `ubuntu`). Keep it private —
   never paste its contents in chat and never commit it.

Then, on your Windows machine:

3. **GitHub** — make sure you can push to
   `https://github.com/abdulrehman7151/DineDesk.git`.
4. **Docker Hub** — create an account; note your username.
5. **Install on Windows:** Git for Windows, VS Code, Terraform
   (`choco install terraform` or the MSI), Python 3 (for local Selenium),
   Docker Desktop (for Step 5 only), and WSL or Git Bash (Ansible only
   runs on Linux — use WSL Ubuntu on Windows).
6. **Decide your secrets** (write them in a local note, never in git):
   a MySQL password, a long random `JWT_SECRET`, and a Grafana admin
   password. You will type them into Jenkins credentials / `kubectl`
   commands only.

(The Oracle Cloud appendix path still uses Step 0 as written in
`docs/ORACLE-SETUP.md` — account + API key + OCIDs. It is not the live
path for this run.)

## Step 1 — Put this DevOps folder into the repo and push (~10 min)

```powershell
git clone https://github.com/abdulrehman7151/DineDesk.git
cd DineDesk
# Copy the contents of devops-dinedesk/ into this repo root, so the repo has:
#   terraform-oci/ terraform/ ansible/ docker/ k8s/ monitoring/ selenium/ scripts/ docs/
#   Jenkinsfile  sonar-project.properties  README.md  .gitignore
git add .
git commit -m "DevOps: Terraform (AWS), Ansible, Docker, K8s, Jenkins, monitoring, Selenium"
git push origin main
```

> 📸 **01-git-push.png** — Windows Terminal showing `git push` succeeding.
> 📸 **02-github-repo.png** — GitHub repo page in Chrome showing the new
> folders and the `Jenkinsfile`.

## Step 2 — The host, and Terraform as the spec (~15 min)

> ⚠️ **Live-run note — read first:** the friend already created this
> server manually in the AWS Console, to the exact spec in `terraform/`
> (`m7i-flex.large`, Ubuntu 26.04, 30 GB gp3, `us-east-1`, the ports in
> `terraform/main.tf`). **Do NOT run `terraform apply` on the live run**
> — it would create a *second* billed instance. Instead, use
> `terraform/` as the documented spec and run `init` / `fmt` /
> `validate` / `plan` only (the plan proves the code provisions exactly
> this host). If you want Terraform to own the live instance instead,
> import it first: `terraform import aws_instance.devops_host <instance-id>`
> and then `terraform plan` must show no changes. Either way, record
> the friend's public IP — you need it in Steps 3, 4, 6 and 8.

```powershell
cd terraform
Copy-Item terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your AWS region (us-east-1), key pair name,
# and instance_type (m7i-flex.large) — defaults already match this run
terraform init
terraform fmt
terraform validate
terraform plan
# terraform apply   # ONLY if you are provisioning from scratch (not the live run)
terraform output public_ip
terraform output demo_urls
```

> 📸 **03-oracle-console-signin.png** — on the live AWS run, take the
> same-numbered shot of the **AWS EC2 console** in Chrome instead
> (EC2 → Instances, region `us-east-1` visible). The checklist filename
> keeps the old Oracle name — see the mapping note in
> `report/report-outline.md` §5.
> 📸 **04-terraform-init.png** — `terraform init` completing.
> 📸 **05-terraform-plan.png** — `terraform plan` summary (VPC, instance `m7i-flex.large`, …).
> 📸 **06-terraform-apply-output.png** — on the live run this is the
> `terraform plan` / `terraform output` showing the host spec; only take
> a real `apply` shot if you provisioned from scratch.
> 📸 **07-oracle-instance-running.png** — on the live AWS run, the EC2
> Instances page instead: state **Running**, type `m7i-flex.large`,
> 2 vCPU / 8 GB, Ubuntu 26.04, public IP visible.
>
> Write the public IP down — you need it in Steps 3, 4, 6 and 8.

## Step 3 — SSH in and configure with Ansible (~30–45 min)

```powershell
# Windows Terminal — test SSH (use your private key path)
ssh -i C:\Users\<you>\.ssh\dinedesk-devops-key ubuntu@<AWS-PUBLIC-IP>
exit
```

```bash
# In WSL Ubuntu on Windows (Ansible does not run natively on Windows):
cd /mnt/c/Users/<you>/DineDesk/ansible
cp inventory.ini.example inventory.ini
# Edit inventory.ini: <AWS-PUBLIC-IP> and the private key path
ansible -i inventory.ini minikube -m ping
ansible-playbook -i inventory.ini site.yml
```

> 📸 **08-ssh-windows-terminal.png** — Windows Terminal SSH session, the
> Ubuntu welcome text and `ubuntu@dinedesk-devops:~$` prompt.
> 📸 **09-ansible-ping.png** — `ansible … -m ping` returning `SUCCESS`.
> 📸 **10-ansible-playbook.png** — playbook finishing with `PLAY RECAP`
> (no `failed=…` other than 0).
> 📸 **11-minikube-docker-status.png** — on the AWS host:
> `minikube status`, `docker --version`, `kubectl get nodes` (Ready).

## Step 4 — Jenkins first run (~15 min)

1. SSH to the host and get the initial admin password:
   `sudo cat /var/lib/jenkins/secrets/initialAdminPassword`
2. Open `http://<AWS-IP>:8080` in Chrome on Windows, paste the password,
   install the suggested plugins, create your admin user.
3. Install the extra plugins: **SonarQube Scanner, Docker Pipeline,
   Prometheus** (Manage Jenkins → Plugins).
4. Configure SonarQube: Manage Jenkins → System → SonarQube servers →
   Name `SonarQube`, URL `http://localhost:9000`. Log in to SonarQube
   (`admin` / `admin` first time, then change it), create a token,
   and add Jenkins credentials: `sonar-token` (secret text).
5. Add Jenkins credentials: `dockerhub-creds` (Docker Hub username +
   password), `mysql-password` (secret text), `jwt-secret` (secret text).
6. Create a Pipeline job: New Item → Pipeline → Pipeline script from SCM →
   Git `https://github.com/abdulrehman7151/DineDesk.git` → Script Path
   `Jenkinsfile` → Save → Build Now.

> 📸 **14-jenkins-unlock-dashboard.png** — Jenkins "Unlock Jenkins" /
> dashboard page in Chrome.

## Step 5 — Local Docker test (optional but recommended, ~15 min)

```powershell
# Docker Desktop running on Windows:
docker compose -f docker/docker-compose.yml up --build
# Open http://localhost:3000 in Chrome — DineDesk homepage loads.
docker compose -f docker/docker-compose.yml down
```

> 📸 **12-docker-build.png** — `docker build` succeeding / `docker images`
> showing `dinedesk:latest`.
> 📸 **13-docker-compose-local.png** — Chrome at `http://localhost:3000`
> showing the DineDesk homepage.

## Step 6 — Run the pipeline and watch it go green (~20 min)

1. In Jenkins, run the Pipeline job (or push any commit — the job polls SCM).
2. Wait through: Checkout → Build → Lint → SonarQube → Quality Gate →
   Trivy FS → Docker Build & Push → Trivy Image → Deploy → Selenium →
   Smoke Test.
3. If SonarQube is still starting on first boot, wait 3–5 minutes and
   re-run the build (see `docs/ARCHITECTURE.md` Gap 6).

> 📸 **15-jenkins-pipeline-green.png** — Jenkins stage view, all stages
> green, build number visible.
> 📸 **16-sonarqube-dashboard.png** — SonarQube project `dinedesk`
> dashboard (Quality Gate status visible).
> 📸 **17-trivy-scan.png** — Trivy output in the Jenkins console
> (or a terminal run) showing the scan completing.

## Step 7 — Verify Kubernetes and the live app (~10 min)

```bash
# On the AWS host:
kubectl -n dinedesk get pods,svc,pvc
kubectl -n dinedesk rollout status deployment/dinedesk
kubectl -n dinedesk logs -l app=dinedesk --tail=30
```

Open `http://<AWS-IP>:30000` in Chrome on Windows.

> 📸 **18-kubectl-get-pods-svc.png** — terminal showing MySQL `Running`
> (1/1) and DineDesk `Running` (2/2), service `dinedesk` NodePort 30000.
> 📸 **19-dinedesk-live-nodeport.png** — Chrome at
> `http://<AWS-IP>:30000` showing the DineDesk homepage.
> 📸 **23-signin-page-live.png** — Chrome at
> `http://<AWS-IP>:30000/signin` showing the sign-in form
> (email + password fields).

## Step 8 — Selenium + monitoring (~15 min)

```bash
# Selenium is already run by the Jenkins pipeline (stage "Selenium Tests").
# To re-run it by hand on the AWS host:
BASE_URL=http://<AWS-IP>:30000 python3 -m pytest selenium/ -v
```

```bash
# Monitoring (on the AWS host):
kubectl apply -f monitoring/prometheus-k8s.yaml
kubectl apply -f monitoring/grafana-provisioning.yaml
kubectl -n monitoring get pods,svc
```

Open `http://<AWS-IP>:30091` (Prometheus → Status → Targets) and
`http://<AWS-IP>:30001` (Grafana → log in as `admin` → "DineDesk Overview").

> 📸 **20-selenium-pytest-pass.png** — terminal showing
> `3 passed` for the Selenium tests.
> 📸 **21-prometheus-targets.png** — Prometheus Targets page, jobs UP.
> 📸 **22-grafana-dashboard.png** — Grafana "DineDesk Overview" dashboard
> with the pod / CPU / memory panels.

## Step 9 — Clean up (do this right after the demo)

```powershell
# From the repo root on Windows:
cd terraform
terraform destroy
```

> 📸 **24-terraform-destroy.png** — `terraform destroy` completing, or the
> AWS EC2 console (EC2 → Instances) showing the instance **Terminated**
> (proof nothing is left running — the friend's account stops being
> charged). If the live instance was created manually by the friend
> (Step 2), terminate it in the EC2 console instead.

## If something fails (most likely)

> The first two rows apply to the **Oracle appendix path only**
> (`terraform-oci/`); they cannot happen on the AWS live run.

| Symptom | Fix |
|---|---|
| `terraform apply` — "Out of host capacity" (OCI appendix) | Ampere free capacity is full in this region — retry, then switch `region` in `terraform.tfvars` in the order `ap-hyderabad-1`, `ap-singapore-1`, `us-ashburn-1` (docs/ORACLE-SETUP.md §7) |
| `terraform apply` — auth / 401 error (OCI appendix) | Wrong tenancy/user OCID, fingerprint, or `private_key_path` in `terraform.tfvars` — re-copy them from Profile → User Settings / API Keys (docs/ORACLE-SETUP.md §3, §5) |
| Ansible `UNREACHABLE` | Wrong IP in `inventory.ini`, or the private key path/permissions (on WSL: `chmod 400` the key); check the AWS security group allows SSH (port 22) |
| Jenkins Quality Gate fails | Open SonarQube, read the failing condition; re-run after SonarQube finishes its first analysis |
| Trivy fails the build | A HIGH/CRITICAL vulnerability was found — that is the scan working. Read the report, note it in your viva answer, and (only for the demo) you may temporarily change `--exit-code 1` to `0` in the Jenkinsfile and say so |
| DineDesk pod `CrashLoopBackOff` | `kubectl -n dinedesk logs -l app=dinedesk` — usually a wrong `DATABASE_URL` secret or MySQL not ready yet; check `kubectl -n dinedesk get pods` for the MySQL pod first |
| Selenium `3 passed` fails on sign-in | The app must be reachable at `BASE_URL`; check Step 7 first — Selenium only proves what is already deployed |
| Grafana panel "No data" | kube-state-metrics not deployed yet — see `docs/ARCHITECTURE.md` Gap 3 |

## Appendix — Oracle Cloud Always Free version (not the primary path)

The Oracle Cloud Always Free version is kept in `terraform-oci/` with its
own README and `docs/ORACLE-SETUP.md`. If the examiner asks for it, the
same Steps 1 and 3–8 apply with `terraform-oci/` instead of `terraform/`,
an `ssh-keygen` key instead of an EC2 key pair, and OCI OCIDs / API key
instead of AWS access keys. Host differences: Ampere A1 Flex
(4 OCPU, 24 GB, Ubuntu 26.04) — the same playbook runs there, with
Minikube at 2 CPU / 4 GB (sized for the 8 GB live host; it fits easily
in 24 GB). The "Out of host capacity" retry in the failure table above
applies to this path only.
