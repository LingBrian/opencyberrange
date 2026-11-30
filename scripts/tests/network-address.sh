#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../network-address.sh"
for endpoint in 192.0.2.1:51820 vpn.example.org:51999; do ocr_is_vpn_endpoint "$endpoint"; done
for endpoint in 192.0.2.256:80 vpn.example:65536 https://vpn.example:443 a..b:80 'user@vpn.example:80' $'host:80\nX=1'; do
    if ocr_is_vpn_endpoint "$endpoint"; then exit 1; fi
done
for prefix in '10.0.0.1/24' '10.100.0.0/16' '192.0.2.9/32'; do ocr_is_ipv4_prefix "$prefix"; done
for prefix in '0.0.0.0/0' '10.0.0.1' '10.0.0.256/24' '10.0.0.1/033' '10.0.0.1/33' '10.0.0.0/8,192.0.2.0/24' $'10.0.0.1/24\nX=1'; do
    if ocr_is_ipv4_prefix "$prefix"; then exit 1; fi
done
for iface in wg0 enp0s3 bond0.42 br-lan abcdefghijklmno; do ocr_is_interface_name "$iface"; done
for iface in '' -option 'wg 0' ../wg0 $'wg0\nfoo' abcdefghijklmnop; do
    if ocr_is_interface_name "$iface"; then exit 1; fi
done
for port in 1 5000 51820 65535; do ocr_is_port "$port"; done
for port in '' 0 65536 999999 080 +80 '80/tcp' $'80\n80'; do
    if ocr_is_port "$port"; then exit 1; fi
done
for bad in '192.168.0.001' '256.0.0.1' $'192.0.2.1\nX=1' 'abc' '::1'; do
    if ocr_is_ipv4 "$bad"; then exit 1; fi
done
ip() { printf '%s\n' 'default dev ppp0 scope link' 'default via 192.0.2.1 dev enp0s3'; }
[[ $(ocr_default_interface) == ppp0 ]]
ip() { echo 'default via 192.0.2.1 dev enp0s3 proto dhcp'; }; [[ $(ocr_default_interface) == enp0s3 ]]
ip() { return 1; }; if ocr_default_interface; then exit 1; fi
ip() { echo '1.1.1.1 dev enp0s3 src 192.0.2.10 uid 0'; }
hostname() { echo '::1 127.0.0.1 198.51.100.1'; }
[[ $(ocr_detect_lan_ipv4) == 192.0.2.10 ]]
ip() { return 1; }
[[ $(ocr_detect_lan_ipv4) == 198.51.100.1 ]]
curl() { case ${!#} in https://api.ipify.org) echo '<html>denied</html>' ;; https://icanhazip.com) return 28 ;; https://ifconfig.me/ip) echo 203.0.113.42 ;; *) return 1 ;; esac; }
[[ $(ocr_detect_external_ipv4) == 203.0.113.42 ]]
curl() { printf '203.0.113.42\nX=1\n'; }
if ocr_detect_external_ipv4; then exit 1; fi
printf 'OK: IPv4 validation, local route selection, bounded external lookup fallbacks\n'
