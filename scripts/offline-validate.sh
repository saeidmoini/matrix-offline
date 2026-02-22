#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "${BASE_DIR}"
REQUIRE_EGRESS_BLOCK="${REQUIRE_EGRESS_BLOCK:-0}"

if [[ "${1:-}" == "--require-egress-block" ]]; then
  REQUIRE_EGRESS_BLOCK=1
fi

echo "[1/6] Validate compose file"
docker compose config >/dev/null

echo "[2/6] Start stack"
docker compose up -d

echo "[3/6] Ensure containers are running"
docker compose ps

echo "[4/6] Ensure matrix network exists"
if ! docker network inspect matrix >/dev/null 2>&1; then
  echo "FAIL: docker network 'matrix' not found"
  exit 1
fi

echo "[5/6] Probe outbound egress"
if docker exec matrix-synapse python - <<'PY' >/dev/null 2>&1
import socket
s = socket.socket()
s.settimeout(4)
s.connect(("1.1.1.1", 443))
PY
then
  synapse_egress="open"
else
  synapse_egress="blocked"
fi

if docker exec matrix-element sh -lc "wget -q -O- --timeout=4 http://1.1.1.1 >/dev/null" >/dev/null 2>&1; then
  element_egress="open"
else
  element_egress="blocked"
fi

if docker exec matrix-nginx sh -lc "wget -q -O- --timeout=4 http://1.1.1.1 >/dev/null" >/dev/null 2>&1; then
  nginx_egress="open"
else
  nginx_egress="blocked"
fi

echo "[6/6] Basic local endpoint checks"
curl -fsS http://127.0.0.1:8080/_matrix/client/versions >/dev/null
curl -fsS -I http://127.0.0.1:8080/ >/dev/null

echo "Egress status: synapse=${synapse_egress}, element=${element_egress}, nginx=${nginx_egress}"
if [[ "${REQUIRE_EGRESS_BLOCK}" == "1" ]]; then
  if [[ "${synapse_egress}" != "blocked" || "${element_egress}" != "blocked" || "${nginx_egress}" != "blocked" ]]; then
    echo "FAIL: Public egress is not fully blocked. Apply scripts/offline-firewall-apply.sh and re-run."
    exit 1
  fi
fi

echo "PASS: Stack is running and endpoints are healthy."
