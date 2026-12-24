#!/usr/bin/env bash
set -euo pipefail

: "${ACR_LOGIN_SERVER:?Set ACR_LOGIN_SERVER}"
: "${ACR_USERNAME:?Set ACR_USERNAME to the ACR push service principal client ID}"
: "${ACR_PASSWORD:?Set ACR_PASSWORD as a secure TeamCity parameter}"
: "${IMAGE_TAG:?Set IMAGE_TAG}"

# Use the scoped AcrPush service principal; do not enable the ACR admin account.
printf '%s' "$ACR_PASSWORD" | docker login "$ACR_LOGIN_SERVER" \
  --username "$ACR_USERNAME" --password-stdin
trap 'docker logout "$ACR_LOGIN_SERVER" >/dev/null 2>&1 || true' EXIT

backend_tag="$ACR_LOGIN_SERVER/nextops-backend:$IMAGE_TAG"
frontend_tag="$ACR_LOGIN_SERVER/nextops-frontend:$IMAGE_TAG"

docker build -t "$backend_tag" applications/backend
docker build -t "$frontend_tag" applications/frontend
docker push "$backend_tag"
docker push "$frontend_tag"

# Pin the release manifest to registry digests, not mutable tags.
backend_image="$(docker image inspect --format='{{index .RepoDigests 0}}' "$backend_tag")"
frontend_image="$(docker image inspect --format='{{index .RepoDigests 0}}' "$frontend_tag")"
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
