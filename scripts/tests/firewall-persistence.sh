#!/usr/bin/env bash
# Exercise exit handling only. Never invoke host UFW, iptables or persistence tools.
set -eu
source <(awk '/^phase_6_firewall_ports\(\) \{/ {show=1} show {print} show && /^}/ {exit}' "$(dirname "$0")/../setup-range-server.sh")
header(){ :; }; info(){ :; }; log(){ :; }; die(){ exit 9; }
VPN_LISTEN_PORT=51820; PEER_MANAGER_PORT=5000
ufw(){ if [[ $1 == status ]]; then printf 'Status: %s\n' "$state"; fi; return 0; }
peer_manager_bind(){ echo 172.17.0.1; }
netfilter-persistent(){ [[ $1 == save ]] && return "$save_rc"; }
for state in active inactive; do
    save_rc=0; (phase_6_firewall_ports) >/dev/null
    save_rc=1; rc=0; (phase_6_firewall_ports) >/dev/null || rc=$?
    [[ $rc == 9 ]]
done
for state in '' unknown; do
    save_rc=0; rc=0
    (netfilter-persistent(){ exit 42; }; phase_6_firewall_ports) >/dev/null || rc=$?
    [[ $rc == 9 ]]
done
printf 'OK: invalid UFW status and failed rule persistence halt installation\n'
