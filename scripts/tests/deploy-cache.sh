#!/usr/bin/env bash
set -e
source "$(dirname "$0")/../deploy-updates.sh"
PLATFORM_DIR=$(mktemp -d); trap 'rm -rf -- "$PLATFORM_DIR"' EXIT; LOG_FILE=/dev/null
unset LOW_RESOURCE_MODE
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
printf 'LOW_RESOURCE_MODE=true\n' > "$PLATFORM_DIR/.env"
OCR_REBUILD_NO_CACHE=false; DRY_RUN=false; result=$(rebuild_containers)
[[ $result == *'CALL:compose build backend'*'CALL:compose build frontend'*'CALL:compose up -d'* ]]
DRY_RUN=true; preview=$(rebuild_containers)
[[ $preview == *'docker compose build backend'*'docker compose build frontend'* && $preview != *CALL:* ]]
printf 'export LOW_RESOURCE_MODE = "true"  # limited VM\r\n' > "$PLATFORM_DIR/.env"
preview=$(rebuild_containers); [[ $preview == *'docker compose build backend'*'docker compose build frontend'* ]]
printf 'LOW_RESOURCE_MODE=true=invalid\n' > "$PLATFORM_DIR/.env"
if (rebuild_containers); then exit 1; fi
LOW_RESOURCE_MODE=false; preview=$(rebuild_containers); [[ $preview == *'docker compose build backend frontend'* ]]
if (OCR_REBUILD_NO_CACHE=invalid; rebuild_containers); then exit 1; fi
echo 'OK: cached upgrade, explicit no-cache, preview and invalid override'
