# Monitoring — Prometheus + Grafana on Minikube

## Deploy

```bash
kubectl apply -f monitoring/prometheus-k8s.yaml
kubectl apply -f monitoring/grafana-provisioning.yaml
kubectl -n monitoring get pods,svc
# Prometheus: http://<AWS-IP>:30091   Grafana: http://<AWS-IP>:30001
# Grafana login: admin / <GRAFANA-ADMIN-PASSWORD> (set it in prometheus-k8s.yaml
# before applying — the file only holds a placeholder).
```

## What is scraped

`monitoring/prometheus/prometheus.yml` is the full reference config
(including Kubernetes service discovery). The `prometheus-config` ConfigMap
in `prometheus-k8s.yaml` carries a minimal version of it (Prometheus itself,
Jenkins, Node Exporter) — enough for the demo; copy the full file into the
ConfigMap if you want the Kubernetes SD jobs too:

- Prometheus itself (`localhost:9090`)
- Jenkins — `host.minikube.internal:8080/prometheus/` (needs the Jenkins
  Prometheus plugin installed)
- Node Exporter on the AWS host — `host.minikube.internal:9100`
  (install it on the host: `sudo apt install prometheus-node-exporter`,
  or run it as a container; Ansible does not install it yet — see Gap 3 in
  `docs/ARCHITECTURE.md`)
- Kubernetes API servers, nodes and pods (service discovery)

## Dashboard

`grafana/dashboards/dinedesk-overview.json` — "DineDesk Overview":
pods running (DineDesk + MySQL), container CPU and memory for the
`dinedesk` namespace. The `kube_pod_info` / `container_*` queries need
kube-state-metrics + cAdvisor data; on a plain Minikube install those
metrics appear once the `metrics-server` addon is enabled (Ansible does
this) and kube-state-metrics is deployed — if a panel shows "No data",
deploy kube-state-metrics from its official release manifests
(`examples/standard/` in the kube-state-metrics repo) and re-check. The
dashboard itself is valid Grafana JSON either way.
