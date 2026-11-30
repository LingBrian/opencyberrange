#!/usr/bin/env bash
set -eu
source <(awk '/^phase_8_verification\(\) \{/ {emit=1} emit {print} emit && /^}/ {exit}' "$(dirname "$0")/../setup-range-server.sh")
tmp=$(mktemp -d); trap 'rm -rf -- "$tmp"' EXIT
PLATFORM_DIR="$tmp/OCR's runtime"; mkdir "$PLATFORM_DIR"; touch "$PLATFORM_DIR/docker-compose.yml"
printf 'JWT_SECRET=test\nDATABASE_URL=test\n' > "$PLATFORM_DIR/.env"
VPN_INTERFACE=nonexistent-test-interface; CYAN='' GREEN='' RED='' NC=''
header(){ :; }; log(){ :; }; info(){ :; }; err(){ :; }; warn(){ :; }
source "$(dirname "$0")/../platform-readiness.sh"
healthy='{"status":"healthy","database":"up"}'; response=$healthy
systemctl(){ return 0; }; curl(){ printf '%s' "$response"; }
docker(){
    if [[ $1 == image ]]; then return 1; fi
    if [[ $2 == -f ]]; then [[ $3 == "$PLATFORM_DIR/docker-compose.yml" ]] || return 1; fi
    case $* in *'--services '*) printf '%s\n' "${!#}" ;; *'SHOW timezone'*) echo UTC ;; esac
}
# Only mock the kernel check to make the fixture independent of the host sysctl.
grep(){ if [[ ${!#} == /proc/sys/net/ipv4/ip_forward ]]; then return 0; fi; command grep "$@"; }
phase_8_verification >/dev/null; [[ $FAIL == 0 ]]
response='<html>proxy fallback</html>'; phase_8_verification >/dev/null; [[ $FAIL == 1 ]]; response=$healthy
printf 'JWT_SECRET=\nDATABASE_URL=test\n' > "$PLATFORM_DIR/.env"
phase_8_verification >/dev/null; [[ $FAIL == 1 ]]
mv "$PLATFORM_DIR/.env" "$tmp/saved-env"
phase_8_verification >/dev/null; [[ $FAIL == 1 ]]
mv "$PLATFORM_DIR/docker-compose.yml" "$tmp/saved-compose"
phase_8_verification >/dev/null; [[ $FAIL == 1 ]]
echo 'OK: quoted path, optional desktop, empty secret, missing environment and absent deployment'
