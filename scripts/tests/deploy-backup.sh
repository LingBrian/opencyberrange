#!/usr/bin/env bash
set -e
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
unset SUDO_USER
export OCR_PLATFORM_DIR="$tmp/runtime"
source "$(dirname "$0")/../deploy-updates.sh"
mkdir -p "$PLATFORM_DIR"
printf 'test-only\n' > "$PLATFORM_DIR/.env"
LOG_FILE="$tmp/log"
DRY_RUN=true; create_backup; [[ ! -e $BACKUP_DIR ]]
DRY_RUN=false; create_backup; first=$LAST_DEPLOY_BACKUP
create_backup; [[ $LAST_DEPLOY_BACKUP != "$first" ]]; cmp "$first/.env" "$PLATFORM_DIR/.env"
# Run main as a standalone child so its actual errexit semantics apply.
# An independent sentinel proves that source update never began.
set +e
(set -e; preflight_checks() { :; }; cp() { return 72; }; git_pull() { touch "$tmp/pulled"; exit 0; }; main) >/dev/null
rc=$?
set -e
[[ $rc == 72 && ! -e $tmp/pulled ]]
printf 'OK: preview, unique backup directories and copy failure propagation\n'
