#!/usr/bin/env bash
set -eu
source <(awk '/^phase_7d_self_signed_cert\(\) \{/ {emit=1} emit {print} emit && /^}/ {exit}' "$(dirname "$0")/../setup-range-server.sh")
tmp=$(mktemp -d); trap 'rm -rf -- "$tmp"' EXIT
PLATFORM_DIR="$tmp"; mkdir "$tmp/certs"
header(){ :; }; info(){ :; }; log(){ :; }; die(){ exit 7; }; sleep(){ :; }
docker(){ echo "$*" >> "$tmp/calls"; }; ocr_check_local_https(){ [[ $ready == yes || ( $ready == restart && -s $tmp/calls ) ]]; }
printf 'original' > "$tmp/certs/selfsigned.crt"; ready=yes
if (phase_7d_self_signed_cert); then exit 1; fi
printf 'original-key' > "$tmp/certs/selfsigned.key"; phase_7d_self_signed_cert; [[ ! -e $tmp/calls ]]
ready=restart; phase_7d_self_signed_cert
[[ $(<"$tmp/calls") == 'compose up -d --no-deps --force-recreate frontend' ]]
ready=no; if (phase_7d_self_signed_cert); then exit 1; fi
[[ $(<"$tmp/certs/selfsigned.crt") == original && $(<"$tmp/certs/selfsigned.key") == original-key ]]
echo 'OK: incomplete pair, healthy skip, frontend-only restart and persistent TLS failure'
