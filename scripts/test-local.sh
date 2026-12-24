#!/usr/bin/env bash
set -euo pipefail
python -m pip install -r applications/backend/requirements.txt
(cd applications/backend && pytest -q)
(cd applications/frontend && npm install && npm run build)
