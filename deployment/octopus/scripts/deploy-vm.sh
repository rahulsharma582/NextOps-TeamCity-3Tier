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

cat > "$workdir/.env" <<EOF
ACR_LOGIN_SERVER=$ACR_LOGIN_SERVER
FRONTEND_IMAGE=$FRONTEND_IMAGE
BACKEND_IMAGE=$BACKEND_IMAGE
EOF
python3 - "$workdir/db.env" "$workdir/backend.env" <<'PY'
import json
import os
import sys
from urllib.parse import quote

password = os.environ["POSTGRES_PASSWORD"]
database_url = (
    "postgresql+psycopg://nextops:"
    + quote(password, safe="")
    + "@db:5432/nextops"
)
with open(sys.argv[1], "w", encoding="utf-8") as db_file:
    for key, value in {
        "POSTGRES_DB": "nextops",
        "POSTGRES_USER": "nextops",
        "POSTGRES_PASSWORD": password,
    }.items():
        db_file.write(f"{key}={json.dumps(value)}\n")
with open(sys.argv[2], "w", encoding="utf-8") as backend_file:
    backend_file.write(f"DATABASE_URL={json.dumps(database_url)}\n")
PY
chmod 600 "$workdir/.env" "$workdir/db.env" "$workdir/backend.env"


ssh -o BatchMode=yes -o StrictHostKeyChecking=yes "${VM_USER}@${VM_HOST}" \
  "cloud-init status --wait && mkdir -p /opt/nextops && chmod 700 /opt/nextops"
scp -q -o BatchMode=yes -o StrictHostKeyChecking=yes \
  "$workdir/docker-compose.yaml" "$workdir/.env" "$workdir/db.env" "$workdir/backend.env" \
  "${VM_USER}@${VM_HOST}:/opt/nextops/"

ssh -o BatchMode=yes -o StrictHostKeyChecking=yes "${VM_USER}@${VM_HOST}" \
  "chmod 600 /opt/nextops/.env /opt/nextops/db.env /opt/nextops/backend.env && cd /opt/nextops && \
   sudo az login --identity --allow-no-subscriptions >/dev/null && \
   sudo az acr login --name '${ACR_LOGIN_SERVER%%.*}' >/dev/null && \
   sudo docker compose pull && sudo docker compose up -d --remove-orphans"

ssh -o BatchMode=yes -o StrictHostKeyChecking=yes "${VM_USER}@${VM_HOST}" \
  "sudo docker image prune -f"
