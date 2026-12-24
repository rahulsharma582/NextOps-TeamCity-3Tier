#!/usr/bin/env bash
set -euo pipefail
: "${AKS_RESOURCE_GROUP:?Set AKS_RESOURCE_GROUP}"
: "${AKS_CLUSTER_NAME:?Set AKS_CLUSTER_NAME}"
: "${K8S_NAMESPACE:=nextops}"
: "${FRONTEND_IMAGE:?Set FRONTEND_IMAGE}"
: "${BACKEND_IMAGE:?Set BACKEND_IMAGE}"

az aks get-credentials --resource-group "$AKS_RESOURCE_GROUP" --name "$AKS_CLUSTER_NAME" --overwrite-existing
kubectl get namespace "$K8S_NAMESPACE" >/dev/null 2>&1 || kubectl create namespace "$K8S_NAMESPACE"
kubectl -n "$K8S_NAMESPACE" set image deployment/frontend frontend="$FRONTEND_IMAGE" --record=false
kubectl -n "$K8S_NAMESPACE" set image deployment/backend backend="$BACKEND_IMAGE" --record=false
kubectl -n "$K8S_NAMESPACE" rollout status deployment/frontend --timeout=5m
kubectl -n "$K8S_NAMESPACE" rollout status deployment/backend --timeout=5m
