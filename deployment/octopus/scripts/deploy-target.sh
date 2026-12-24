#!/usr/bin/env bash
set -euo pipefail

: "${DEPLOY_TARGET:?Set DEPLOY_TARGET to vm, appservice, or aks}"
: "${FRONTEND_IMAGE:?Set FRONTEND_IMAGE to the immutable frontend image reference}"
: "${BACKEND_IMAGE:?Set BACKEND_IMAGE to the immutable backend image reference}"

case "${DEPLOY_TARGET,,}" in
  vm)
    bash deployment/octopus/scripts/deploy-vm.sh
    ;;
  appservice)
    bash deployment/octopus/scripts/deploy-appservice.sh
    ;;
  aks)
    bash deployment/octopus/scripts/deploy-aks.sh
    ;;
  *)
    echo "Unsupported DEPLOY_TARGET: ${DEPLOY_TARGET}. Allowed: vm, appservice, aks." >&2
    exit 2
    ;;
esac

: "${API_BASE_URL:?Set API_BASE_URL to the deployed application API endpoint}"
bash deployment/octopus/scripts/smoke-test.sh
