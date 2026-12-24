#!/usr/bin/env bash
set -euo pipefail
: "${AKS_RESOURCE_GROUP:?Set AKS_RESOURCE_GROUP}"
: "${AKS_CLUSTER_NAME:?Set AKS_CLUSTER_NAME}"
: "${K8S_NAMESPACE:=nextops}"
: "${FRONTEND_IMAGE:?Set FRONTEND_IMAGE}"
: "${BACKEND_IMAGE:?Set BACKEND_IMAGE}"
: "${DATABASE_URL:?Set DATABASE_URL as a sensitive Octopus variable}"

az aks get-credentials --resource-group "$AKS_RESOURCE_GROUP" --name "$AKS_CLUSTER_NAME" --overwrite-existing
kubectl get namespace "$K8S_NAMESPACE" >/dev/null 2>&1 || kubectl create namespace "$K8S_NAMESPACE"

# Create/update the Kubernetes secret without putting the connection string in shell history.
kubectl -n "$K8S_NAMESPACE" create secret generic nextops-db \
  --from-literal=database-url="$DATABASE_URL" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl -n "$K8S_NAMESPACE" set image deployment/frontend frontend="$FRONTEND_IMAGE"
kubectl -n "$K8S_NAMESPACE" set image deployment/backend backend="$BACKEND_IMAGE"
kubectl -n "$K8S_NAMESPACE" rollout status deployment/frontend --timeout=5m
kubectl -n "$K8S_NAMESPACE" rollout status deployment/backend --timeout=5m
