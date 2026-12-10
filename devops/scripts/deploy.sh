#!/usr/bin/env bash
# Deploy DineDesk to Minikube (manual path — Jenkins does this automatically).
# Run on the EC2 host. Requires: minikube running, kubectl configured,
# MYSQL_PASSWORD and JWT_SECRET exported (never hard-code them here).
set -euo pipefail
: "${MYSQL_PASSWORD:?set MYSQL_PASSWORD first}"
: "${JWT_SECRET:?set JWT_SECRET first}"
kubectl -n dinedesk create secret generic mysql-secret \
  --from-literal=mysql-root-password="$MYSQL_PASSWORD" \
  --from-literal=mysql-password="$MYSQL_PASSWORD" \
  --from-literal=mysql-database=dinedesk \
  --from-literal=mysql-user=dinedesk \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl -n dinedesk create secret generic dinedesk-secret \
  --from-literal=jwt-secret="$JWT_SECRET" \
  --from-literal=database-url="mysql://dinedesk:$MYSQL_PASSWORD@mysql:3306/dinedesk" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -k k8s/
kubectl -n dinedesk rollout status deployment/mysql --timeout=300s
kubectl -n dinedesk rollout status deployment/dinedesk --timeout=300s
kubectl -n dinedesk get pods,svc
echo "DineDesk should be live at http://$(minikube ip):30000 (or http://<EC2-IP>:30000)"
