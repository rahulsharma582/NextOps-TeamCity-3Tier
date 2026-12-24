#!/usr/bin/env bash
set -euo pipefail
: "${API_BASE_URL:?Set API_BASE_URL, e.g. https://api.example.com}"
for endpoint in health ready; do
  echo "Checking $endpoint"
  curl --fail --silent --show-error --retry 12 --retry-delay 5 --retry-connrefused \
    "${API_BASE_URL%/}/$endpoint" >/dev/null
done
echo "Smoke tests passed."
