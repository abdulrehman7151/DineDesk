# Kubernetes — DineDesk on Minikube

## Apply order (run on the AWS host, or let Jenkins do it)

```bash
kubectl apply -f namespace.yaml
kubectl apply -f mysql-secret.yaml      # replace <...> placeholders first, or create via kubectl create secret
kubectl apply -f mysql-pvc.yaml
kubectl apply -f mysql-deployment.yaml
kubectl apply -f mysql-service.yaml
kubectl apply -f dinedesk-configmap.yaml
kubectl apply -f dinedesk-secret.yaml   # replace <...> placeholders first
kubectl apply -f dinedesk-deployment.yaml
kubectl apply -f dinedesk-service.yaml
kubectl apply -f ingress.yaml          # optional
# or all at once (after the secrets are filled in):
kubectl apply -k .
```

## Verify

```bash
kubectl -n dinedesk get pods,svc,pvc
kubectl -n dinedesk rollout status deployment/dinedesk
kubectl -n dinedesk logs -l app=dinedesk --tail=50
minikube ip   # DineDesk is at http://<AWS-IP>:30000 (NodePort)
```

## Notes

- MySQL is a single replica with a 5 Gi PVC (stateful data must not scale to 2).
- DineDesk runs 2 replicas behind a NodePort 30000 service.
- The `prisma-migrate` initContainer runs `npx prisma migrate deploy` so the
  MySQL schema exists before the app serves traffic.
- Images use `imagePullPolicy: Never` because Jenkins builds the image
  directly into Minikube's Docker daemon (`minikube image load` / docker-env).
  If you push to Docker Hub instead, change the image to
  `<dockerhub-user>/dinedesk:<tag>` and the policy to `IfNotPresent`.
