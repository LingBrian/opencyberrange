#!/usr/bin/env bash
set -e
unset SUDO_USER
tmp=$(mktemp -d); trap 'rm -rf -- "$tmp"' EXIT
export OCR_PLATFORM_DIR="$tmp/runtime"
source "$(dirname "$0")/../deploy-updates.sh" --dry-run
mkdir -p "$PLATFORM_DIR"
printf 'services: {}\n' > "$PLATFORM_DIR/docker-compose.yml"
LOG_FILE="$tmp/deploy.log"; STATE_FILE="$tmp/state"
docker() { [[ $* == 'compose version' ]]; }
main > "$tmp/output"
grep -q '更新预览结束' "$tmp/output"
if grep -q '部署更新完成' "$tmp/output"; then exit 1; fi
[[ ! -e $LOG_FILE && ! -e $STATE_FILE && ! -e $BACKUP_DIR ]]
[[ $(<"$PLATFORM_DIR/docker-compose.yml") == 'services: {}' ]]
echo 'OK: preview never records a completed update'
