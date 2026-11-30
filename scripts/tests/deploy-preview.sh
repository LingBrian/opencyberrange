#!/usr/bin/env bash
set -e
unset SUDO_USER
tmp=$(mktemp -d); trap 'rm -rf -- "$tmp"' EXIT
export OCR_PLATFORM_DIR="$tmp/runtime"
source "$(dirname "$0")/../deploy-updates.sh" --dry-run
mkdir -p "$PLATFORM_DIR"
printf 'services: {}\n' > "$PLATFORM_DIR/docker-compose.yml"
LOG_FILE="$tmp/deploy.log"; STATE_FILE="$tmp/state"
docker() { case $* in 'compose version') return 0 ;; 'compose config --quiet') return "$config_rc" ;; *) return 1 ;; esac; }
config_rc=0
if (preflight_checks) >/dev/null; then exit 1; fi
printf 'TEST_ONLY=1\n' > "$PLATFORM_DIR/.env"
config_rc=1
if (preflight_checks) >/dev/null; then exit 1; fi
config_rc=0
main > "$tmp/output"
grep -q '更新预览结束' "$tmp/output"
if grep -q '部署更新完成' "$tmp/output"; then exit 1; fi
[[ ! -e $LOG_FILE && ! -e $STATE_FILE && ! -e $BACKUP_DIR ]]
[[ $(<"$PLATFORM_DIR/docker-compose.yml") == 'services: {}' ]]
echo 'OK: preview never records a completed update'
