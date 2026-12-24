#!/usr/bin/env bash
set -euo pipefail

: "${VM_HOST:?Set VM_HOST to the VM private IP or private DNS name}"
: "${VM_USER:=azureuser}"
: "${FRONTEND_IMAGE:?Set FRONTEND_IMAGE}"
: "${BACKEND_IMAGE:?Set BACKEND_IMAGE}"
: "${ACR_LOGIN_SERVER:?Set ACR_LOGIN_SERVER}"
: "${POSTGRES_PASSWORD:?Set POSTGRES_PASSWORD as a sensitive Octopus variable}"

command -v python3 >/dev/null || { echo "python3 is required on the Octopus worker" >&2; exit 1; }
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
cp deployment/vm/docker-compose.yaml "$workdir/docker-compose.yaml"

encoded_password="$(POSTGRES_PASSWORD="$POSTGRES_PASSWORD" python3 -c 'import os, urllib.parse; print(urllib.parse.quote(os.environ["POSTGRES_PASSWORD"], safe=""))')"
cat > "$workdir/.env" <<EOF
ACR_LOGIN_SERVER=$ACR_LOGIN_SERVER
FRONTEND_IMAGE=$FRONTEND_IMAGE
BACKEND_IMAGE=$BACKEND_IMAGE
POSTGRES_DB=nextops
POSTGRES_USER=nextops
POSTGRES_PASSWORD=$POSTGRES_PASSWORD
DATABASE_URL=postgresql+psycopg://nextops:$encoded_password@db:5432/nextops
EOF
chmod 600 "$workdir/.env"

ssh -o BatchMode=yes -o StrictHostKeyChecking=yes "${VM_USER}@${VM_HOST}" \
  "cloud-init status --wait && mkdir -p /opt/nextops && chmod 700 /opt/nextops"
scp -q -o BatchMode=yes -o StrictHostKeyChecking=yes \
  "$workdir/docker-compose.yaml" "$workdir/.env" \
  "${VM_USER}@${VM_HOST}:/opt/nextops/"

ssh -o BatchMode=yes -o StrictHostKeyChecking=yes "${VM_USER}@${VM_HOST}" \
  "chmod 600 /opt/nextops/.env && cd /opt/nextops && \
   sudo az login --identity --allow-no-subscriptions >/dev/null && \
   sudo az acr login --name '${ACR_LOGIN_SERVER%%.*}' >/dev/null && \
   sudo docker compose pull && sudo docker compose up -d --remove-orphans"

ssh -o BatchMode=yes -o StrictHostKeyChecking=yes "${VM_USER}@${VM_HOST}" \
  "sudo docker image prune -f"
