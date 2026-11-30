#!/usr/bin/env bash
# Explicit allowlist: test runners must not invoke installers against the host.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
cases=(mirror-modes network-address installer-keys install-safety deploy-cache deploy-backup deploy-preview deploy-source host-packages host-status tls-resume firewall-persistence)
case ${1:-} in
    '') ;;
    --compose) cases+=(deploy-compose-patch) ;;
    *) printf '用法：bash %s [--compose]\n' "$0" >&2; exit 2 ;;
esac
(( $# <= 1 )) || exit 2
# Avoid inherited source/region choices changing what the fixtures exercise.
unset OCR_UPDATE_SOURCE OCR_REBUILD_NO_CACHE SUDO_USER
for name in "${cases[@]}"; do
    printf '\n[部署回归] %s\n' "$name"
    bash "$here/$name.sh" || { printf '未通过：%s\n' "$name" >&2; exit 1; }
done
printf '\n通过 %d 组部署回归检查。\n' "${#cases[@]}"
