#!/usr/bin/env bash
set -euo pipefail

BASE_URL="https://chat.irani-site.ir"

curl -fsS "$BASE_URL/_matrix/client/versions" >/dev/null
curl -fsS -I "$BASE_URL/" >/dev/null

echo "Health check OK"
