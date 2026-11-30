#!/usr/bin/env bash
# Run from the target deployment directory. Read-only; no env dumps or logs.
set -euo pipefail
if [[ $# != 0 ]]; then printf '用法：在部署目录运行 bash measure-platform.sh（通过 COMPOSE_FILE 选择生产模板）。\n' >&2; exit 2; fi
printf 'sample_utc\t%s\n' "$(date -u +%FT%TZ)"
printf 'service\timage_bytes\tcpu_percent\tmemory_usage_limit\twritable_layer_bytes\n'
for service in db backend frontend; do
    id=$(docker compose ps --status running -q "$service")
    if [[ -z $id ]]; then printf '%s\tnot-running\n' "$service"; continue; fi
    while IFS= read -r container; do
        image=$(docker inspect --format '{{.Image}}' "$container")
        bytes=$(docker image inspect --format '{{.Size}}' "$image")
        stats=$(docker stats --no-stream --format $'{{.CPUPerc}}\t{{.MemUsage}}' "$container")
        layer=$(docker inspect --size --format '{{.SizeRw}}' "$container")
        printf '%s\t%s\t%s\t%s\n' "$service" "$bytes" "$stats" "$layer"
    done <<< "$id"
done
