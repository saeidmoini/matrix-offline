#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo $0"
  exit 1
fi

net_id="$(docker network inspect -f '{{.Id}}' matrix)"
bridge_if="br-${net_id:0:12}"

delete_rule() {
  while iptables -C DOCKER-USER "$@" 2>/dev/null; do
    iptables -D DOCKER-USER "$@"
  done
}

delete_rule -i "${bridge_if}" -m conntrack --ctstate NEW -j REJECT
delete_rule -i "${bridge_if}" -d 127.0.0.0/8 -j ACCEPT
delete_rule -i "${bridge_if}" -d 192.168.0.0/16 -j ACCEPT
delete_rule -i "${bridge_if}" -d 172.16.0.0/12 -j ACCEPT
delete_rule -i "${bridge_if}" -d 10.0.0.0/8 -j ACCEPT
delete_rule -i "${bridge_if}" -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
delete_rule -i "${bridge_if}" -o "${bridge_if}" -j ACCEPT

echo "Removed offline egress policy from ${bridge_if}"
