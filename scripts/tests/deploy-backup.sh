#!/usr/bin/env bash
set -e
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
unset SUDO_USER
export OCR_PLATFORM_DIR="$tmp/runtime"
source "$(dirname "$0")/../deploy-updates.sh"
mkdir -p "$PLATFORM_DIR"
printf 'test-only\n' > "$PLATFORM_DIR/.env"
mkdir -p "$PLATFORM_DIR/db"; printf 'services: {}\n' > "$PLATFORM_DIR/docker-compose.yml"
printf '#!/bin/sh\n# prior deployment\n' > "$PLATFORM_DIR/db/ensure-db-password.sh"
LOG_FILE="$tmp/log"
DRY_RUN=true; create_backup; [[ ! -e $BACKUP_DIR ]]
DRY_RUN=false; create_backup; first=$LAST_DEPLOY_BACKUP
create_backup; [[ $LAST_DEPLOY_BACKUP != "$first" ]]; cmp "$first/.env" "$PLATFORM_DIR/.env"
for file in docker-compose.yml db/ensure-db-password.sh; do cmp "$first/$file" "$PLATFORM_DIR/$file"; done
STATE_FILE="$tmp/state.json"
# Exercise JSON quoting, and check that the exact backup (not its parent) is recorded.
LAST_DEPLOY_BACKUP+=' "测试"'; update_state
python3 - "$STATE_FILE" "$LAST_DEPLOY_BACKUP" <<'PY'
import json, sys
from pathlib import Path
state = json.loads(Path(sys.argv[1]).read_text(encoding='utf-8'))
assert state['backup_path'] == sys.argv[2] and state['platform_applied'] is True
PY
cp "$STATE_FILE" "$tmp/expected"
(python3() { return 1; }; update_state); cmp "$tmp/expected" "$STATE_FILE"
# Run main as a standalone child so its actual errexit semantics apply.
# An independent sentinel proves that source update never began.
set +e
(set -e; preflight_checks() { :; }; cp() { return 72; }; git_pull() { touch "$tmp/pulled"; exit 0; }; main) >/dev/null
rc=$?
set -e
[[ $rc != 0 && ! -e $tmp/pulled ]]
printf 'OK: preview, unique backup directories and copy failure propagation\n'
