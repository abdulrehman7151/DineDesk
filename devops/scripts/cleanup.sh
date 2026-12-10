#!/usr/bin/env bash
# Stop the demo and its charges. Run from the repo root on Windows.
# 1) Delete the K8s workloads, 2) stop Minikube, 3) destroy the EC2 host.
set -euo pipefail
kubectl delete namespace dinedesk monitoring --ignore-not-found=true || true
minikube stop || true
cd terraform && terraform destroy
echo "Done. Verify in the AWS Console that the instance is terminated."
