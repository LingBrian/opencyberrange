#!/usr/bin/env bash
# Print only validated addresses; never interpolate an external response into .env.
ocr_is_ipv4() {
    local value=$1 n
    local -a octets
    [[ $value =~ ^(0|[1-9][0-9]{0,2})(\.(0|[1-9][0-9]{0,2})){3}$ ]] || return 1
    IFS=. read -ra octets <<< "$value"
    for n in "${octets[@]}"; do ((n <= 255)) || return 1; done
}

# Accept only explicit IPv4 prefixes; reject /0 (would match all destinations).
ocr_is_ipv4_prefix() {
    local value=$1 address=${1%/*} prefix=${1##*/}
    [[ $value == */* && $prefix =~ ^[1-9][0-9]?$ ]] && ((prefix <= 32)) && ocr_is_ipv4 "$address"
}

# Safe subset for names embedded in WireGuard paths and service configuration.
ocr_is_interface_name() {
    local LC_ALL=C
    [[ $1 =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]{0,14}$ ]]
}

ocr_is_port() {
    [[ $1 =~ ^[1-9][0-9]{0,4}$ ]] && (( $1 <= 65535 ))
}

ocr_default_interface() {
    local name
    name=$(ip -4 route show default 2>/dev/null | awk '$1=="default" && !found {for(i=2;i<NF;i++) if ($i=="dev") {print $(i+1); found=1; break}}') || return 1
    ocr_is_interface_name "$name" || return 1
    printf '%s\n' "$name"
}

# IPv4 or DNS name (including ASCII IDNA form) for this IPv4 deployment.
ocr_is_platform_host() {
    local LC_ALL=C host=$1
    if [[ $host =~ ^[0-9.]+$ ]]; then ocr_is_ipv4 "$host"; return; fi
    [[ ${#host} -le 253 && $host =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*$ ]]
}

ocr_is_vpn_endpoint() {
    [[ $1 == *:* ]] && ocr_is_platform_host "${1%:*}" && ocr_is_port "${1##*:}"
}

ocr_detect_lan_ipv4() {
    local address
    # Route lookup uses the local kernel table; it does not send traffic.
    address=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<NF;i++) if ($i=="src") {print $(i+1); exit}}') || address=''
    if ocr_is_ipv4 "$address"; then printf '%s\n' "$address"; return 0; fi
    for address in $(hostname -I 2>/dev/null); do
        if ocr_is_ipv4 "$address" && [[ $address != 127.* ]]; then printf '%s\n' "$address"; return 0; fi
    done
    return 1
}

ocr_detect_external_ipv4() {
    local url address
    for url in https://api.ipify.org https://icanhazip.com https://ifconfig.me/ip; do
        address=$(curl -q -4fsS --connect-timeout 3 --max-time 5 --max-filesize 128 "$url" 2>/dev/null) || continue
        if ocr_is_ipv4 "$address"; then printf '%s\n' "$address"; return 0; fi
    done
    return 1
}
