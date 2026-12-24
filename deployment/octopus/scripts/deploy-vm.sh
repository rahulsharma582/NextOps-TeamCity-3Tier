#!/usr/bin/env bash
set -euo pipefail
: "${VM_HOST:?Set VM_HOST}"
: "${VM_USER:?Set VM_USER}"
: "${FRONTEND_IMAGE:?Set FRONTEND_IMAGE}"
: "${BACKEND_IMAGE:?Set BACKEND_IMAGE}"
: "${ACR_LOGIN_SERVER:?Set ACR_LOGIN_SERVER}"

# This script runs on an Octopus worker with network access to the VM.
# Configure SSH key authentication via the worker/Octopus SSH endpoint; do not pass private keys as variables.
ssh -o BatchMode=yes -o StrictHostKeyChecking=yes "${VM_USER}@${VM_HOST}" \
  "export ACR_LOGIN_SERVER='${ACR_LOGIN_SERVER}' FRONTEND_IMAGE='${FRONTEND_IMAGE}' BACKEND_IMAGE='${BACKEND_IMAGE}'; \
   cd /opt/nextops && docker compose pull && docker compose up -d --remove-orphans"
ssh -o BatchMode=yes -o StrictHostKeyChecking=yes "${VM_USER}@${VM_HOST}" \
  "docker image prune -f"
