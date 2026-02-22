#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo $0"
  exit 1
fi

net_id="$(docker network inspect -f '{{.Id}}' matrix)"
bridge_if="br-${net_id:0:12}"

if ! ip link show "${bridge_if}" >/dev/null 2>&1; then
  echo "Bridge interface not found: ${bridge_if}"
  echo "Start the compose stack first."
  exit 1
fi

ensure_rule() {
  if ! iptables -C DOCKER-USER "$@" 2>/dev/null; then
    iptables -I DOCKER-USER 1 "$@"
  fi
}

# Allow container-to-container traffic on matrix bridge.
ensure_rule -i "${bridge_if}" -o "${bridge_if}" -j ACCEPT

# Allow replies for already established connections.
ensure_rule -i "${bridge_if}" -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# Allow traffic from matrix containers to private/local ranges.
ensure_rule -i "${bridge_if}" -d 10.0.0.0/8 -j ACCEPT
ensure_rule -i "${bridge_if}" -d 172.16.0.0/12 -j ACCEPT
ensure_rule -i "${bridge_if}" -d 192.168.0.0/16 -j ACCEPT
ensure_rule -i "${bridge_if}" -d 127.0.0.0/8 -j ACCEPT

# Block new outbound connections initiated by matrix containers to public internet.
ensure_rule -i "${bridge_if}" -m conntrack --ctstate NEW -j REJECT

echo "Applied offline egress policy on ${bridge_if}"
iptables -S DOCKER-USER | sed -n "1,120p"
