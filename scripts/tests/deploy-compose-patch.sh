#!/usr/bin/env bash
set -eu
SUDO_USER=''
root=$(cd "$(dirname "$0")/../.." && pwd)
source "$root/scripts/deploy-updates.sh"
tmp=$(mktemp -d); trap 'rm -rf -- "$tmp"' EXIT
PLATFORM_DIR=$tmp; LOG_FILE="$tmp/log"; export COMPOSE_PROJECT_NAME=ocr-patch-test
export LABS_HOST_PATH=/tmp/example-only
file="$tmp/docker-compose.yml"
cat > "$file" <<'YAML'
services:
  db:
    image: postgres:15-alpine
    container_name: ocr-db
    volumes:
      - postgres_data:/var/lib/postgresql/data
  backend:
    image: backend:test
    volumes:
      - ${LABS_HOST_PATH}:/labs:ro
  frontend:
    image: frontend:test
    container_name: ocr-frontend
volumes:
  postgres_data:
YAML
cp "$file" "$tmp/base"
DRY_RUN=true; patch_runtime_compose; cmp "$file" "$tmp/base"
DRY_RUN=false; patch_runtime_compose
! cmp -s "$file" "$tmp/base"; cp "$file" "$tmp/patched"
patch_runtime_compose; cmp "$file" "$tmp/patched"
printf 'invalid: [\n' >> "$file"; cp "$file" "$tmp/invalid"
if (patch_runtime_compose); then exit 1; fi
cmp "$file" "$tmp/invalid"; ! compgen -G "$tmp/.compose-patch-*" >/dev/null
printf 'OK: real Compose validation; preview, idempotence and failed patch preservation\n'
