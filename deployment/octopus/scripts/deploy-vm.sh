#!/usr/bin/env bash
set -euo pipefail

: "${VM_HOST:?Set VM_HOST to the VM private IP or private DNS name}"
: "${VM_USER:=azureuser}"
: "${FRONTEND_IMAGE:?Set FRONTEND_IMAGE}"
: "${BACKEND_IMAGE:?Set BACKEND_IMAGE}"
: "${ACR_LOGIN_SERVER:?Set ACR_LOGIN_SERVER}"
: "${ACR_PULL_USERNAME:?Set ACR_PULL_USERNAME to the pull-only service principal client ID}"
: "${ACR_PULL_PASSWORD:?Set ACR_PULL_PASSWORD as a sensitive Octopus variable}"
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
        db_file.write(f"{key}={json.dumps(value).replace(chr(36), chr(36) * 2)}\\n")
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
  "chmod 600 /opt/nextops/.env /opt/nextops/db.env /opt/nextops/backend.env"

# Stream the short-lived ACR credential over SSH stdin; it is not placed in command arguments.
printf '%s' "$ACR_PULL_PASSWORD" | ssh -o BatchMode=yes -o StrictHostKeyChecking=yes "${VM_USER}@${VM_HOST}" \
  "sudo docker login '$ACR_LOGIN_SERVER' --username '$ACR_PULL_USERNAME' --password-stdin"

ssh -o BatchMode=yes -o StrictHostKeyChecking=yes "${VM_USER}@${VM_HOST}" \
  "set +e; cd /opt/nextops; sudo docker compose pull && sudo docker compose up -d --remove-orphans; status=\$?; sudo docker logout '$ACR_LOGIN_SERVER' >/dev/null 2>&1 || true; exit \$status"

ssh -o BatchMode=yes -o StrictHostKeyChecking=yes "${VM_USER}@${VM_HOST}" \
  "sudo docker image prune -f"
