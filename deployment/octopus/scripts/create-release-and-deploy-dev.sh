#!/usr/bin/env bash
set -euo pipefail
: "${OCTOPUS_URL:?Set OCTOPUS_URL}"
: "${OCTOPUS_API_KEY:?Set OCTOPUS_API_KEY as a masked TeamCity secure parameter}"
: "${OCTOPUS_SPACE:?Set OCTOPUS_SPACE}"
: "${OCTOPUS_PROJECT:=NextOps-3Tier}"
: "${OCTOPUS_ENVIRONMENT:=Dev}"
: "${IMAGE_TAG:?Set immutable IMAGE_TAG}"
: "${GIT_COMMIT:=$(git rev-parse HEAD)}"
: "${ACR_LOGIN_SERVER:?Set ACR_LOGIN_SERVER}"

frontend="$ACR_LOGIN_SERVER/nextops-frontend:$IMAGE_TAG"
backend="$ACR_LOGIN_SERVER/nextops-backend:$IMAGE_TAG"

# Authenticate without printing the API key.
OCTOPUS_CLI_API_KEY="$OCTOPUS_API_KEY" octopus login --server "$OCTOPUS_URL" --no-prompt
trap 'octopus logout >/dev/null 2>&1 || true' EXIT
octopus release create --project "$OCTOPUS_PROJECT" --space "$OCTOPUS_SPACE" \
  --version "$IMAGE_TAG" --no-prompt
octopus release deploy --project "$OCTOPUS_PROJECT" --space "$OCTOPUS_SPACE" \
  --version "$IMAGE_TAG" --environment "$OCTOPUS_ENVIRONMENT" \
  --variable "Images.Frontend:$frontend" \
  --variable "Images.Backend:$backend" \
  --variable "Git.Commit:$GIT_COMMIT" --no-prompt
octopus logout
trap - EXIT
