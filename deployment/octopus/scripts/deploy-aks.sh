#!/usr/bin/env bash
set -euo pipefail
: "${AKS_RESOURCE_GROUP:?Set AKS_RESOURCE_GROUP}"
: "${AKS_CLUSTER_NAME:?Set AKS_CLUSTER_NAME}"
: "${K8S_NAMESPACE:=nextops}"
: "${FRONTEND_IMAGE:?Set FRONTEND_IMAGE}"
: "${BACKEND_IMAGE:?Set BACKEND_IMAGE}"
: "${DATABASE_URL:?Set DATABASE_URL as a sensitive Octopus variable}"

az aks get-credentials --resource-group "$AKS_RESOURCE_GROUP" --name "$AKS_CLUSTER_NAME" --overwrite-existing
kubectl apply -f deployment/kubernetes/namespace.yaml
kubectl apply -f deployment/kubernetes/backend.yaml
kubectl apply -f deployment/kubernetes/frontend.yaml
kubectl apply -f deployment/kubernetes/hpa.yaml

# Write the sensitive value to a short-lived, permission-restricted worker file.
secret_file="$(mktemp)"
chmod 600 "$secret_file"
trap 'rm -f "$secret_file"' EXIT
printf 'database-url=%s\n' "$DATABASE_URL" > "$secret_file"
kubectl -n "$K8S_NAMESPACE" create secret generic nextops-db \
  --from-env-file="$secret_file" --dry-run=client -o yaml | kubectl apply -f -
rm -f "$secret_file"
trap - EXIT

kubectl -n "$K8S_NAMESPACE" set image deployment/frontend frontend="$FRONTEND_IMAGE"
kubectl -n "$K8S_NAMESPACE" set image deployment/backend backend="$BACKEND_IMAGE"
kubectl -n "$K8S_NAMESPACE" rollout status deployment/frontend --timeout=5m
kubectl -n "$K8S_NAMESPACE" rollout status deployment/backend --timeout=5m
