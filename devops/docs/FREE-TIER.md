# AWS Free Tier Variant — DineDesk DevOps on t3.micro (1 GB RAM)

**Author:** Abdul Rehman (solo) · **Deadline:** 11 December 2026
**Host:** AWS EC2 `t3.micro` — 2 vCPU, **1 GB RAM**, 30 GB EBS gp3
**Files:** `terraform-free-tier/` (provisioning), `ansible/site-free-tier.yml`
(setup), `k8s/free-tier/` (slimmed MySQL + DineDesk manifests).
The standard `m7i-flex.large` pack in `terraform/` + `ansible/site.yml` is
the primary path — this is an additional variant, not a replacement.

## What the Free Tier actually gives you

- **750 hours/month of t3.micro, for 12 months** from the day the AWS
  account was created. 750 h = one t3.micro running 24×7 for a month.
  A second instance, or any bigger instance type, is billed on-demand.
- **30 GB of EBS per month.** This variant provisions exactly 30 GB gp3.
  Do not add a second volume or a snapshot you keep.
- **After 12 months** the Free Tier ends and the same instance costs
  ~$0.0104/hour (~$7.60/month). Destroy it after the demo either way:
  `terraform destroy` in `terraform-free-tier/`.

## What fits on 1 GB — and what does NOT

t3.micro has ~978 MiB usable RAM. The full stack from the standard pack
needs roughly 4–16 GB if everything runs at once:

| Service | Memory it needs | On t3.micro? |
|---|---|---|
| Ubuntu 26.04 + systemd | ~180 MB | Yes — always on |
| Docker daemon | ~120 MB | Yes — always on |
| Jenkins (Java) | ~600 MB with `-Xmx512m` | Yes — **alone** |
| Minikube node (kube-system pods alone) | ~250–300 MB of its 700 MB | Yes — **alone** |
| MySQL 8 (slimmed) | ~150 MB with 128 MB buffer pool | Yes — inside Minikube only |
| DineDesk / Next.js (slimmed) | ~200–250 MB with 256 MB Node heap | Yes — inside Minikube only |
| SonarQube container | ~2 GB (Elasticsearch alone) | **No — dropped** |
| Prometheus + Grafana | ~300–400 MB together | **Briefly only, then stopped** |

**Rule: Jenkins and Minikube must never run at the same time on this
machine.** Together they need ~1.3 GB before MySQL or DineDesk even start,
and the Linux OOM killer will kill MySQL or Jenkins in the middle of your
demo. Everything below is built around running them **sequentially**.

## The lightweight plan — exact start/stop order

### Phase 0 — Provision (same as standard pack)
```powershell
cd terraform-free-tier
terraform init; terraform plan; terraform apply   # note the public_ip
cd ../ansible
ansible-playbook -i inventory.ini site-free-tier.yml
```
The playbook installs Docker, kubectl, Minikube, Java 21, Node 20, Trivy
and headless Chrome, caps Jenkins at 512 MB heap, adds a 2 GB swap file,
starts Jenkins once to verify it, then **stops Jenkins and starts
Minikube** (`--cpus=1 --memory=700 --disk-size=10g`). It installs **no
SonarQube container**. End state after Ansible: Minikube RUNNING, Jenkins
STOPPED, ~700 MB node for the cluster.

### Phase 1 — Build with Jenkins (Minikube STOPPED)
```bash
minikube stop
sudo systemctl start jenkins
# Chrome: http://<IP>:8080 — run the pipeline.
# It runs Checkout → Install & Build → Lint/Test → Trivy FS Scan
# → Docker Build & Push → Trivy Image Scan, then STOP at the
# 'Deploy to Minikube' stage (it needs Minikube running, which needs
# Jenkins stopped — see Phase 2). If the pipeline fails at Deploy,
# that is expected in Free Tier mode: the image is already built.
sudo systemctl stop jenkins
```

### Phase 2 — Deploy + serve (Jenkins STOPPED)
```bash
minikube start --driver=docker --cpus=1 --memory=700 --disk-size=10g
minikube image load dinedesk:latest
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/mysql-secret.yaml k8s/mysql-pvc.yaml
kubectl apply -f k8s/free-tier/mysql-deployment.yaml
kubectl apply -f k8s/dinedesk-secret.yaml k8s/dinedesk-configmap.yaml
kubectl apply -f k8s/free-tier/dinedesk-deployment.yaml
kubectl apply -f k8s/dinedesk-service.yaml
kubectl -n dinedesk get pods,svc   # mysql 1/1, dinedesk 1/1, NodePort 30000
# Chrome: http://<IP>:30000 — DineDesk live. Take screenshots 18, 19, 23 now.
```

### Phase 3 — Selenium (Jenkins still STOPPED, Minikube RUNNING)
```bash
python3 -m pytest selenium/ -v   # expects 3 passed, against http://<IP>:30000
```

### Phase 4 — Monitoring, briefly (Minikube RUNNING)
```bash
kubectl apply -f monitoring/prometheus-k8s.yaml
kubectl apply -f monitoring/grafana-provisioning.yaml
# Chrome: http://<IP>:30091 (Prometheus Targets) and http://<IP>:30001
# (Grafana dashboard). Take screenshots 21 and 22, then STOP them:
kubectl -n monitoring delete deployment prometheus grafana 2>/dev/null || true
# If Prometheus/Grafana will not start or the node OOMs, skip this phase:
# the dashboard screenshot is a bonus, the pipeline is the graded part.
```

### Phase 5 — Destroy
```powershell
terraform destroy   # in terraform-free-tier/
```

## Exact memory flags chosen

- **Minikube:** `minikube start --driver=docker --cpus=1 --memory=700 --disk-size=10g`
  (700 MB is the whole node; kube-system takes ~250–300 MB of it.)
- **Jenkins:** `JAVA_OPTS="-Djava.awt.headless=true -Xms256m -Xmx512m -XX:+UseG1GC -XX:MaxGCPauseMillis=200"`
  (set in `/etc/default/jenkins` by `site-free-tier.yml`; the Jenkins
  default heap would try for ~2 GB and OOM immediately.)
- **MySQL:** `--innodb-buffer-pool-size=128M --innodb-log-file-size=16M --innodb-buffer-pool-instances=1 --performance-schema=OFF --skip-host-cache --skip-name-resolve`
  (in `k8s/free-tier/mysql-deployment.yaml`; pod requests 128Mi / limits 256Mi,
  was 512Mi / 1Gi in the standard manifest.)
- **DineDesk:** `NODE_OPTIONS=--max-old-space-size=256`, **1 replica**
  (was 2; pod requests 128Mi / limits 384Mi, was 512Mi / 1Gi).
- **Swap:** 2 GB `/swapfile`, `vm.swappiness=10` (last-resort safety net;
  swap is slow, it only stops the OOM killer from ending the demo).
- **Minikube addons:** only `metrics-server`; `ingress` is skipped
  (~100 MB saved — the demo uses NodePort 30000 instead).

## What was dropped / disabled for 1 GB RAM (the trade-off)

1. **SonarQube container — dropped.** `sonarqube:lts-community` runs
   Elasticsearch and needs ~2 GB RAM by itself, more than the whole
   t3.micro. The bonus security scan in this variant is **Trivy only**
   (filesystem + image scans, which are already stages in the
   `Jenkinsfile`). If you want a SonarQube result to show, use the free
   **SonarCloud** scan from the pipeline instead of a local container:
   point the `SonarQube Scan` stage at SonarCloud with a free token —
   no RAM used on the host. Either way, say so in the report: "SonarQube
   local container omitted on Free Tier (2 GB requirement); Trivy scan
   shown instead."
2. **Jenkins 'Deploy to Minikube' stage — skipped in Free Tier mode.**
   It needs Minikube running while Jenkins is running. The deploy is
   done manually in Phase 2 (`minikube image load` + `kubectl apply`)
   after Jenkins is stopped. The pipeline still proves CI; the deploy
   step is the same commands, run sequentially.
3. **DineDesk replicas 2 → 1.** A second pod does not fit in 700 MB.
4. **Prometheus + Grafana — brief only.** They are applied, screenshotted,
   then deleted. Do not leave them running while DineDesk serves.
5. **Ingress addon — disabled.** NodePort is used instead.
6. **k3s alternative (if Minikube will not start):** if `minikube start`
   fails with OOM even at 700 MB, install k3s instead — it runs the
   control plane in ~300–400 MB total instead of Minikube's ~700 MB
   node:
   ```bash
   curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--disable=traefik --write-kubeconfig-mode=644" sh -
   sudo k3s kubectl get nodes
   ```
   Then use `sudo k3s kubectl` in place of `kubectl`, and `sudo k3s ctr images import`
   in place of `minikube image load`. The same `k8s/free-tier/` manifests
   apply unchanged. Note this swap in the report if you use it.

## Free Tier screenshot notes

Same 24 screenshots as `docs/SCREENSHOT-CHECKLIST.md`, with these
changes: shot 7 shows `t3.micro`, 2 vCPU / 1 GiB, 30 GB; shot 10 runs
`site-free-tier.yml` (not `site.yml`); shot 11 shows
`minikube status` with 1 CPU / 700 MB; shot 16 (SonarQube dashboard)
is **skipped** — take shot 17 (Trivy) as the security evidence instead
and note the SonarQube trade-off above; shot 18 shows `dinedesk` pods
`Running 1/1`, not `2/2`. Everything else is identical.
