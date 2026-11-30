#!/usr/bin/env bash
set -e
source "$(dirname "$0")/../deploy-updates.sh"
PLATFORM_DIR=$(pwd); LOG_FILE=/dev/null
docker() { printf 'CALL:%s\n' "$*"; }
systemctl() { return 1; }
for mode in false true; do
    OCR_REBUILD_NO_CACHE=$mode
    cmd='build backend frontend'; if [[ $mode == true ]]; then cmd='build --no-cache backend frontend'; fi
    DRY_RUN=true; preview=$(rebuild_containers)
    [[ $preview == *"docker compose $cmd"* && $preview != *CALL:* ]]
    DRY_RUN=false; result=$(rebuild_containers)
    [[ $result == *"CALL:compose $cmd"* && $result == *'CALL:compose up -d'* ]]
done
if (OCR_REBUILD_NO_CACHE=invalid; rebuild_containers); then exit 1; fi
echo 'OK: cached upgrade, explicit no-cache, preview and invalid override'
