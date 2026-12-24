#!/usr/bin/env bash
set -euo pipefail
: "${AZURE_RESOURCE_GROUP:?Set AZURE_RESOURCE_GROUP}"
: "${FRONTEND_APP_NAME:?Set FRONTEND_APP_NAME}"
: "${BACKEND_APP_NAME:?Set BACKEND_APP_NAME}"
: "${FRONTEND_IMAGE:?Set FRONTEND_IMAGE}"
: "${BACKEND_IMAGE:?Set BACKEND_IMAGE}"

az webapp config container set --resource-group "$AZURE_RESOURCE_GROUP" \
  --name "$FRONTEND_APP_NAME" --container-image-name "$FRONTEND_IMAGE"
az webapp config container set --resource-group "$AZURE_RESOURCE_GROUP" \
  --name "$BACKEND_APP_NAME" --container-image-name "$BACKEND_IMAGE"
az webapp restart --resource-group "$AZURE_RESOURCE_GROUP" --name "$FRONTEND_APP_NAME"
az webapp restart --resource-group "$AZURE_RESOURCE_GROUP" --name "$BACKEND_APP_NAME"
