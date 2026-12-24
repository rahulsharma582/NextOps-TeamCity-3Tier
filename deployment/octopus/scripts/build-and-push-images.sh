#!/usr/bin/env bash
set -euo pipefail
: "${ACR_LOGIN_SERVER:?Set ACR_LOGIN_SERVER}"
: "${IMAGE_TAG:?Set IMAGE_TAG}"

az acr login --name "${ACR_LOGIN_SERVER%%.*}"
docker build -t "$ACR_LOGIN_SERVER/nextops-backend:$IMAGE_TAG" applications/backend
docker build -t "$ACR_LOGIN_SERVER/nextops-frontend:$IMAGE_TAG" applications/frontend
docker push "$ACR_LOGIN_SERVER/nextops-backend:$IMAGE_TAG"
docker push "$ACR_LOGIN_SERVER/nextops-frontend:$IMAGE_TAG"

# Lock published tags so a release cannot be silently overwritten.
az acr repository update --name "${ACR_LOGIN_SERVER%%.*}" \\
  --image "nextops-backend:$IMAGE_TAG" --write-enabled false
az acr repository update --name "${ACR_LOGIN_SERVER%%.*}" \\
  --image "nextops-frontend:$IMAGE_TAG" --write-enabled false

mkdir -p artifacts
cat > artifacts/release-manifest.json <<EOF
{
  "releaseVersion": "$IMAGE_TAG",
  "gitCommit": "$(git rev-parse HEAD)",
  "frontendImage": "$ACR_LOGIN_SERVER/nextops-frontend:$IMAGE_TAG",
  "backendImage": "$ACR_LOGIN_SERVER/nextops-backend:$IMAGE_TAG"
}
EOF
