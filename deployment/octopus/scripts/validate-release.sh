#!/usr/bin/env bash
set -euo pipefail

manifest="${1:-release-manifest.json}"
command -v jq >/dev/null || { echo "ERROR: jq is required"; exit 1; }
test -f "$manifest" || { echo "ERROR: release manifest not found: $manifest"; exit 1; }

frontend="$(jq -r '.frontendImage // empty' "$manifest")"
backend="$(jq -r '.backendImage // empty' "$manifest")"
version="$(jq -r '.releaseVersion // empty' "$manifest")"

[[ -n "$version" && -n "$frontend" && -n "$backend" ]] || {
  echo "ERROR: releaseVersion, frontendImage and backendImage are required"; exit 1;
}
for image in "$frontend" "$backend"; do
  [[ "$image" == *.azurecr.io/*:* || "$image" == *.azurecr.io/*@sha256:* ]] || {
    echo "ERROR: image must be a fully qualified ACR reference with tag or digest: $image"; exit 1;
  }
  [[ "$image" != *REPLACE_* ]] || { echo "ERROR: example placeholder found in image reference"; exit 1; }
done
echo "Release manifest $version validated."
