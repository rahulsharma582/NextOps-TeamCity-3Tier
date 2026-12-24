#!/usr/bin/env bash
set -euo pipefail

: "${ACR_LOGIN_SERVER:?Set ACR_LOGIN_SERVER}"
: "${ACR_USERNAME:?Set ACR_USERNAME to the ACR push service principal client ID}"
: "${ACR_PASSWORD:?Set ACR_PASSWORD as a secure TeamCity parameter}"
: "${IMAGE_TAG:?Set IMAGE_TAG}"

# Use the scoped AcrPush service principal; do not enable the ACR admin account.
workdir="$(mktemp -d)"
trap 'docker logout "$ACR_LOGIN_SERVER" >/dev/null 2>&1 || true; rm -rf "$workdir"' EXIT
printf '%s' "$ACR_PASSWORD" | docker login "$ACR_LOGIN_SERVER" \
  --username "$ACR_USERNAME" --password-stdin

backend_tag="$ACR_LOGIN_SERVER/nextops-backend:$IMAGE_TAG"
frontend_tag="$ACR_LOGIN_SERVER/nextops-frontend:$IMAGE_TAG"

docker build -t "$backend_tag" applications/backend
docker build -t "$frontend_tag" applications/frontend

command -v trivy >/dev/null || { echo "ERROR: Trivy is required to scan built images" >&2; exit 1; }
trivy image --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 "$backend_tag"
trivy image --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 "$frontend_tag"

docker push "$backend_tag" 2>&1 | tee "$workdir/backend-push.log"
docker push "$frontend_tag" 2>&1 | tee "$workdir/frontend-push.log"

# Pin the release manifest to registry digests, not mutable tags.
backend_digest="$(awk '/digest: sha256:/ { print $3; exit }' "$workdir/backend-push.log")"
frontend_digest="$(awk '/digest: sha256:/ { print $3; exit }' "$workdir/frontend-push.log")"
backend_image="$ACR_LOGIN_SERVER/nextops-backend@$backend_digest"
frontend_image="$ACR_LOGIN_SERVER/nextops-frontend@$frontend_digest"
[[ "$backend_image" == *@sha256:* && "$frontend_image" == *@sha256:* ]] || {
  echo "ERROR: unable to resolve immutable ACR image digests" >&2
  exit 1
}

mkdir -p artifacts
cat > artifacts/release-manifest.json <<EOF
{
  "releaseVersion": "$IMAGE_TAG",
  "gitCommit": "$(git rev-parse HEAD)",
  "frontendImage": "$frontend_image",
  "backendImage": "$backend_image"
}
EOF

docker logout "$ACR_LOGIN_SERVER" >/dev/null
trap - EXIT
rm -rf "$workdir"
