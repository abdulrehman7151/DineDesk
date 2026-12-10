# Architecture — DineDesk DevOps (3-Tier)

**Author:** Abdul Rehman (solo) · **Deadline:** 11 December 2026

## 1. The 3-tier application (DineDesk, unchanged)

DineDesk is a restaurant-management app: restaurant owners manage menus,
tables and QR codes; guests scan a table QR code and order from the menu;
kitchen staff follow live orders. Source:
https://github.com/abdulrehman7151/DineDesk.git (Next.js 16.3.6, React 19,
Prisma 7.10, MySQL via `@prisma/adapter-mariadb`).

```
┌─────────────────────────────────────────────────────────────────┐
│ TIER 1 — PRESENTATION (Frontend)                                │
│ Next.js App Router: app/page.tsx (landing), app/(auth)/*        │
│ (signin / signup), app/admin/* (menu, orders, tables, staff),   │
│ app/kitchen/*, app/r/[restaurantSlug] (guest QR menu),          │
│ components/* (TableQRCode, MenuItemForm, OrderStatusTracker…)   │
└──────────────────────────────┬──────────────────────────────────┘
                               │ Server Actions / service calls
                               ▼
┌─────────────────────────────────────────────────────────────────┐
│ TIER 2 — APPLICATION / API (Backend)                            │
│ No REST API routes — logic lives in Next.js Server Actions      │
│ (actions/authAction.ts, actions/MenuAdd.ts, actions/orderAction.ts…)
│ + services/ (Authservices, MenuServices, OrderServices…)        │
│ + lib/ (prisma.ts, authtoke.ts JWT, mailer.ts, cloudinary.ts)   │
└──────────────────────────────┬──────────────────────────────────┘
                               │ Prisma Client → DATABASE_URL
                               ▼
┌─────────────────────────────────────────────────────────────────┐
│ TIER 3 — DATA (Database)                                        │
│ MySQL 8.0 — prisma/schema.prisma models: User, Restaurant,      │
│ RestaurantUser, MenuItem, MenuItemSize, Table, Order, OrderItem │
│ (orders flow PENDING → PREPARING → READY → SERVED / CANCELLED)  │
└─────────────────────────────────────────────────────────────────┘
```

## 2. Infrastructure (where it runs)

```
Your Windows laptop (Git, VS Code, Windows Terminal, Chrome)
        │ git push
        ▼
GitHub — github.com/abdulrehman7151/DineDesk.git
        │ webhook / Jenkins poll
        ▼
AWS EC2 m7i-flex.large (2 vCPU, 8 GB RAM, 30 GB gp3, Ubuntu 26.04, us-east-1) — built by a friend to the spec in Terraform (`terraform/`); see the live-run note in docs/STEP-BY-STEP.md Step 2
  ├─ Jenkins :8080            (CI/CD, installed by Ansible)
  ├─ SonarQube :9000          (Docker, installed by Ansible)
  ├─ Docker + Trivy           (image build + scan)
  └─ Minikube (Docker driver, 2 CPU / 4 GB) — installed by Ansible
       ├─ namespace dinedesk
       │    ├─ mysql Deployment (1 replica) + PVC 5Gi + Service :3306
       │    └─ dinedesk Deployment (2 replicas) + Service NodePort 30000
       └─ namespace monitoring
            ├─ Prometheus Deployment + Service NodePort 30091
            └─ Grafana Deployment + Service NodePort 30001
```

## 3. CI/CD pipeline (Jenkinsfile — declarative)

```
Checkout → Install & Build (npm ci, next build) → Lint
  → SonarQube scan → Quality Gate (fail the build if it fails)
  → Trivy filesystem scan (fail on HIGH / CRITICAL)
  → Docker build & push (Docker Hub)
  → Trivy image scan (fail on HIGH / CRITICAL)
  → Deploy to Minikube (kubectl apply -k k8s/, rollout status)
  → Selenium tests (headless Chrome, pytest, 3 tests)
  → Post-deploy smoke test (curl homepage, kubectl get pods,svc)
```

Deployment is fully automated: a `git push` is the only manual action;
Jenkins does the build, scans, image push, Kubernetes deploy and tests.

## 4. Tool → instructor requirement

| Tool | Role in this project |
|---|---|
| Git / GitHub | Source of truth; Jenkins checks out every build from it |
| Terraform | Provisions the AWS host + VPC + security group (`terraform/`, `m7i-flex.large`); Oracle version kept in `terraform-oci/` as an appendix |
| Ansible | Configures the host: Docker, kubectl, Minikube, Jenkins, Java 21, Node 20, Trivy, Chrome, SonarQube (`ansible/site.yml`) |
| Docker | Multi-stage image of DineDesk (`docker/Dockerfile`); local compose test (`docker/docker-compose.yml`) |
| Kubernetes / Minikube | MySQL + DineDesk + monitoring namespaces (`k8s/`, `monitoring/`) |
| Jenkins | The whole pipeline above (`Jenkinsfile`) |
| Prometheus | Scrapes Jenkins, Node Exporter, Kubernetes (`monitoring/prometheus/`) |
| Grafana | "DineDesk Overview" dashboard (`monitoring/grafana/dashboards/`) |
| Selenium | 3 headless smoke tests on the live app (`selenium/`) |
| SonarQube (bonus) | Code-quality scan + Quality Gate in the pipeline |
| Trivy (bonus) | Filesystem + image vulnerability scans, fail on HIGH/CRITICAL |

## 5. Gaps, assumptions and honest limits

1. **No AWS/GitHub access was available while building this** — nothing here
   has been run against a real EC2 instance. Every command is written from
   the tools' documented behaviour; run `docs/STEP-BY-STEP.md` in order and
   screenshot each step (see `docs/SCREENSHOT-CHECKLIST.md`). The Terraform
   was not validated with `terraform validate` either — Terraform
   is not installed on the build machine; run `terraform fmt` / `validate`
   on Windows first (Step 2).
2. **Environment variables (required):** `DATABASE_URL`
   (`mysql://dinedesk:<password>@mysql:3306/dinedesk`) and `JWT_SECRET`.
   Optional: `CLOUDINARY_*` (menu-item image upload) and `EMAIL_USER` /
   `EMAIL_PASS` (password reset mail). Without Cloudinary the app still
   starts and the tested pages load; image upload will fail at runtime.
   Set them as Kubernetes Secrets — never in git (see `k8s/*-secret.yaml`).
3. **Grafana dashboard queries need kube-state-metrics + cAdvisor.**
   The dashboard JSON is valid, but the `kube_pod_info` / `container_*`
   panels show "No data" until kube-state-metrics is deployed from its
   official release manifests. Node Exporter on the host is also not
   installed by Ansible yet (`sudo apt install prometheus-node-exporter`).
4. **Jenkins runs as the `jenkins` user; Minikube was started as `ubuntu`.**
   Ansible copies the kubeconfig to the Jenkins user, and the pipeline
   avoids `minikube docker-env` (it uses `minikube image load` instead).
   If `kubectl` fails from Jenkins, check that copy step first.
5. **DineDesk has no REST API routes and no unit-test suite.** Tier 2 is
   Server Actions, so the automated tests are the lint + build gates and
   the Selenium UI tests. The Selenium tests do not log in or place an
   order — no test account is seeded (see `selenium/README.md`).
6. **SonarQube needs ~2 GB RAM** on top of Jenkins + Minikube; on the
   `m7i-flex.large` (8 GB) it fits, on anything smaller it will not start. If it
   fails, the pipeline's Quality Gate stage fails — either give it time to
   start (first boot takes minutes) or temporarily skip that stage for the
   demo.
7. **Google Fonts:** the landing page uses `next/font/google`; the build
   and the running app need internet access to fetch fonts. The AWS
   security group allows all outbound traffic for this reason.
8. **Costs:** **~$4.76 for 2 days** — `m7i-flex.large` $0.0958/hour +
   30 GB gp3. Destroy the instance (`terraform destroy`, or terminate it
   in the EC2 console) immediately after the demo anyway, so nothing is
   left running — left on it is ~$70/month.
9. **Capacity (OCI appendix path only):** Ampere Always Free is often out
   of capacity in `ap-mumbai-1` — `terraform apply` in `terraform-oci/`
   can fail with "Out of host capacity". Retry, then switch region in
   the order `ap-hyderabad-1`, `ap-singapore-1`, `us-ashburn-1` (see
   `docs/ORACLE-SETUP.md` §7). The Ubuntu image is looked up per region,
   so no code change is needed. This does not affect the AWS live run.
10. **Oracle appendix:** the Oracle Cloud Always Free version is kept in
    `terraform-oci/` (Ampere A1 Flex, Ubuntu 26.04). It is not the
    primary path for this run.
