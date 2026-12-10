# Screenshot Checklist — DineDesk DevOps on Oracle Cloud (Windows only, 24 screenshots)

> **🆓 FREE TIER variant (AWS t3.micro, 1 GB RAM):** same 24 screenshots,
> with these changes — shot 7 shows `t3.micro`, 2 vCPU / 1 GiB, 30 GB
> (not Ampere A1 Flex); shot 10 runs `site-free-tier.yml`; shot 11 shows
> Minikube with 1 CPU / 700 MB; shot 16 (SonarQube dashboard) is skipped
> — use shot 17 (Trivy) as the security evidence and note the trade-off
> in `docs/FREE-TIER.md`; shot 18 shows `dinedesk` pods `Running 1/1`,
> not `2/2`. Run order is sequential: Jenkins screenshots first
> (Minikube stopped), then Minikube/DineDesk screenshots (Jenkins
> stopped) — see `docs/FREE-TIER.md` Phases 1–4.

**Author:** Abdul Rehman (solo) · **Deadline:** 11 December 2026
**Host:** Oracle Cloud Always Free — Ampere A1 Flex, 4 OCPU / 24 GB RAM
(`terraform-oci/`). The AWS files in `terraform/` are an appendix only.

Take every screenshot on **Windows** (Windows Terminal / PowerShell, Chrome
on Windows, VS Code on Windows). `Win + Shift + S` or Snipping Tool.
**No macOS screenshots.** Save them in a folder called `screenshots/` in
the repo root (or next to your report) using exactly these filenames.
Tick each one off as you take it. The "Step" column points at
`docs/STEP-BY-STEP.md`.

| # | Filename | Step | Exact action | What the screenshot MUST show |
|---|---|---|---|---|
| 1 | `01-git-push.png` | 1 | Windows Terminal: `git push origin main` | `git push` output ending in `main -> main` / "Everything up-to-date" is not enough — show a real push |
| 2 | `02-github-repo.png` | 1 | Chrome: GitHub repo page | Repo `abdulrehman7151/DineDesk` with folders `terraform-oci/`, `ansible/`, `k8s/`, `Jenkinsfile` visible |
| 3 | `03-oracle-console-signin.png` | 2 | Chrome: Oracle Cloud Console home | You signed in to Oracle Cloud (tenancy name / region `ap-mumbai-1` visible in the corner) |
| 4 | `04-terraform-init.png` | 2 | Windows Terminal: `terraform init` (in `terraform-oci/`) | `Terraform has been successfully initialized!` |
| 5 | `05-terraform-plan.png` | 2 | Windows Terminal: `terraform plan` | Plan summary, e.g. `Plan: 8 to add, 0 to change, 0 to destroy` |
| 6 | `06-terraform-apply-output.png` | 2 | Windows Terminal: `terraform apply` | `Apply complete!` plus the `public_ip` output value |
| 7 | `07-oracle-instance-running.png` | 2 | Chrome: Compute → Instances | Instance state **Running**, shape `VM.Standard.A1.Flex`, 4 OCPU / 24 GB, public IP visible |
| 8 | `08-ssh-windows-terminal.png` | 3 | Windows Terminal: `ssh -i … ubuntu@<IP>` | Ubuntu welcome text and the `ubuntu@dinedesk-devops:~$` prompt |
| 9 | `09-ansible-ping.png` | 3 | WSL: `ansible -i inventory.ini minikube -m ping` | `SUCCESS` / `"ping": "pong"` for `devops-host` |
| 10 | `10-ansible-playbook.png` | 3 | WSL: `ansible-playbook -i inventory.ini site.yml` | End of the run with `PLAY RECAP` and `failed=0` |
| 11 | `11-minikube-docker-status.png` | 3 | AWS host terminal: `minikube status`, `docker --version`, `kubectl get nodes` | Minikube `Running`, Docker version line, node `Ready` |
| 12 | `12-docker-build.png` | 5 | Windows Terminal: `docker build -f docker/Dockerfile -t dinedesk:latest .` | Build finishing (`naming to docker.io/library/dinedesk:latest`) or `docker images` listing `dinedesk latest` |
| 13 | `13-docker-compose-local.png` | 5 | Chrome: `http://localhost:3000` | DineDesk homepage loading from local Docker Compose |
| 14 | `14-jenkins-unlock-dashboard.png` | 4 | Chrome: `http://<AWS-IP>:8080` | Jenkins "Unlock Jenkins" page or the Jenkins dashboard after first login |
| 15 | `15-jenkins-pipeline-green.png` | 6 | Chrome: Jenkins pipeline run | Stage view with all stages green (Checkout → … → Smoke Test) and the build number |
| 16 | `16-sonarqube-dashboard.png` | 6 | Chrome: `http://<AWS-IP>:9000` → project `dinedesk` | SonarQube project dashboard with the Quality Gate status |
| 17 | `17-trivy-scan.png` | 6 | Jenkins console output (or terminal) | Trivy scan output for the filesystem/image — show it completing (and the result it reports) |
| 18 | `18-kubectl-get-pods-svc.png` | 7 | AWS host terminal: `kubectl -n dinedesk get pods,svc,pvc` | `mysql` pod `Running 1/1`, `dinedesk` pods `Running 2/2`, service `dinedesk` NodePort `30000` |
| 19 | `19-dinedesk-live-nodeport.png` | 7 | Chrome: `http://<AWS-IP>:30000` | DineDesk homepage served from Minikube (address bar shows the OCI IP and `:30000`) |
| 20 | `20-selenium-pytest-pass.png` | 8 | Terminal: `python3 -m pytest selenium/ -v` | `3 passed` (homepage, sign-in, guest-menu tests) |
| 21 | `21-prometheus-targets.png` | 8 | Chrome: `http://<AWS-IP>:30091` → Status → Targets | Prometheus Targets page with the jobs `UP` |
| 22 | `22-grafana-dashboard.png` | 8 | Chrome: `http://<AWS-IP>:30001` → "DineDesk Overview" | Grafana dashboard with the pod / CPU / memory panels (note "No data" if kube-state-metrics is not installed yet — see ARCHITECTURE.md Gap 3) |
| 23 | `23-signin-page-live.png` | 7 | Chrome: `http://<AWS-IP>:30000/signin` | Live sign-in page with the email and password fields (the page the Selenium tests check) |
| 24 | `24-terraform-destroy.png` | 9 | Windows Terminal: `terraform destroy` (in `terraform-oci/`, or Oracle Console) | `Destroy complete!` or the Compute instance state **Terminated** |

## Before you submit

- [ ] All 24 files exist, named exactly as above, in order.
- [ ] Every screenshot is visibly Windows (Windows Terminal / Chrome on
      Windows taskbar) — none from macOS or a Linux desktop.
- [ ] No screenshot shows a password, access key, OCID, `.pem` contents or
      token. If one does, retake it with the secret covered.
- [ ] The IP address in shots 6, 7, 19 and 23 is the same OCI public IP.
- [ ] The Jenkins build number in shot 15 matches the run that produced
      shots 16, 17, 18 and 20 (same pipeline run, same day).
