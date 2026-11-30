#!/usr/bin/env bash
#
# Enable Docker userns-remap (S1 follow-on: close container-create -> host-root).
#
# With userns-remap the container's root (uid 0) maps to an unprivileged subuid
# on the host, so a compromised backend that spawns `-v /:/host` can no longer
# write host-root files. Validate with scripts/security/test-rootless-escape.sh
# (FAIL before, PASS after).
#
# HARD PREREQUISITE -- no KVM/privileged workloads on this host:
#   userns-remap is daemon-wide and cannot grant the host root that KVM or
#   privileged containers need, so it BREAKS: the FWIDS labs (privileged +
#   /dev/kvm OPNsense VM) AND the Enterprise shared VMs (Dockur Windows, spawned
#   with /dev/kvm). It suits Lite / Lite-SOC, which have neither. The guard below
#   refuses when it detects privileged labs, /dev/kvm labs, or shared_vms:true in
#   the entitlement, unless OCR_ACK_FWIDS=1.
#
# COST -- userns-remap uses a SEPARATE storage root (/var/lib/docker/<uid>.<gid>),
#   so after `systemctl restart docker` the daemon starts with NO images/
#   containers/volumes: base images re-pull, lab images rebuild on first spawn,
#   and named volumes must be re-created/restored. Run in a maintenance window.
#
# Usage (needs root; self-elevates):
#   enable-userns-remap.sh --dry-run [outfile]   generate the merged daemon.json
#                                                 to a temp file and print it; the
#                                                 live daemon is untouched (safe).
#   enable-userns-remap.sh apply [--restart]      back up + write daemon.json;
#                                                 restart docker only with --restart.
#   enable-userns-remap.sh rollback               restore the most recent backup.
#
set -uo pipefail

DAEMON_JSON="/etc/docker/daemon.json"
BACKUP="${DAEMON_JSON}.ocr-bak"
REMAP_USER="${OCR_USERNS_USER:-default}"

MODE="${1:-}"; [ -n "$MODE" ] || { echo "用法：$0 [--dry-run [outfile] | apply [--restart] | rollback]"; exit 2; }

# --dry-run just writes a file; everything else needs root.
if [ "$MODE" != "--dry-run" ] && [ "$(id -u)" != 0 ]; then exec sudo -E "$0" "$@"; fi

# Produce the merged daemon.json on stdout: preserve an existing config (needs jq
# to merge safely) and set userns-remap. If a config exists and jq is missing,
# refuse rather than clobber unrelated daemon settings.
render_config() {
  if [ -s "$DAEMON_JSON" ]; then
    if command -v jq >/dev/null 2>&1; then
      jq --arg u "$REMAP_USER" '. + {"userns-remap":$u}' "$DAEMON_JSON"
    else
      echo "ERROR: $DAEMON_JSON 已存在，但未安装 jq，无法安全合并配置。" >&2
      echo "       请安装 jq，或手动加入 \"userns-remap\": \"$REMAP_USER\"。" >&2
      return 1
    fi
  else
    printf '{\n  "userns-remap": "%s"\n}\n' "$REMAP_USER"
  fi
}

hardware_guard() {
  # userns-remap cannot grant the host root that privileged labs or /dev/kvm
  # passthrough need. Three things break it, across dev tree and installed
  # artifact layouts:
  #   1. FWIDS labs         -- privileged: true in a compose
  #   2. any /dev/kvm lab   -- device passthrough (FWIDS, and future KVM labs)
  #   3. shared VMs         -- Dockur Windows is spawned in code with /dev/kvm;
  #                            the only static signal is shared_vms:true in the
  #                            edition entitlement.
  local labdirs="" d n_priv n_kvm shared=""
  for d in platform/labs labs; do [ -d "$d" ] && labdirs="$labdirs $d"; done
  n_priv=$(grep -rlE 'privileged:\s*true' $labdirs 2>/dev/null | wc -l | tr -d ' ')
  n_kvm=$(grep -rl '/dev/kvm' $labdirs 2>/dev/null | wc -l | tr -d ' ')
  for e in backend/data/entitlement.json backend/app/data/entitlement.json platform/backend/data/entitlement.json; do
    [ -f "$e" ] && grep -qE '"shared_vms"\s*:\s*true' "$e" && shared="yes"
  done
  if { [ "${n_priv:-0}" != 0 ] || [ "${n_kvm:-0}" != 0 ] || [ -n "$shared" ]; } && [ "${OCR_ACK_FWIDS:-0}" != 1 ]; then
    echo "已拒绝：当前主机或版本需要有 root 权限的 Docker 守护进程，userns-remap 会导致功能失效：" >&2
    [ "${n_priv:-0}" != 0 ] && echo "          - $n_priv 个特权模式（FWIDS）靶场 Compose 文件" >&2
    [ "${n_kvm:-0}"  != 0 ] && echo "          - $n_kvm 个使用 /dev/kvm 透传的靶场" >&2
    [ -n "$shared" ]        && echo "          - shared_vms:true（Enterprise Dockur Windows 使用 /dev/kvm）" >&2
    echo "          userns-remap 适用于无 KVM 的 Lite / Lite-SOC；可设置 OCR_ACK_FWIDS=1 覆盖检查。" >&2
    return 1
  fi
}

case "$MODE" in
  --dry-run)
    OUT="${2:-/tmp/ocr-daemon.json.preview}"
    render_config > "$OUT" || exit 1
    echo "[userns] 预演：合并后的 daemon.json 已写入 $OUT（未修改运行中的守护进程）"
    echo "----------------------------------------------------------------------"
    cat "$OUT"
    echo "----------------------------------------------------------------------"
    command -v jq >/dev/null 2>&1 && { jq empty "$OUT" && echo "[userns] JSON 格式有效"; }
    ;;
  apply)
    hardware_guard || exit 1
    [ -f "$DAEMON_JSON" ] && cp -a "$DAEMON_JSON" "$BACKUP" && echo "[userns] 已备份 $DAEMON_JSON -> $BACKUP"
    tmp="$(render_config)" || exit 1
    mkdir -p "$(dirname "$DAEMON_JSON")"
    printf '%s\n' "$tmp" > "$DAEMON_JSON"
    echo "[userns] 已将 userns-remap=$REMAP_USER 写入 $DAEMON_JSON"
    if [ "${2:-}" = "--restart" ]; then
      echo "[userns] 正在重启 Docker（存储根目录将变化，镜像需重新拉取）..."
      systemctl restart docker
      echo "[userns] Docker 已重启。请运行 scripts/security/test-rootless-escape.sh 验证（预期 PASS）"
    else
      echo "[userns] 尚未重启。请在维护窗口运行：systemctl restart docker"
      echo "         随后重新拉取基础镜像并重建服务，再运行"
      echo "         scripts/security/test-rootless-escape.sh 验证（预期 PASS）。"
    fi
    ;;
  rollback)
    if [ -f "$BACKUP" ]; then
      cp -a "$BACKUP" "$DAEMON_JSON"; echo "[userns] 已从 $BACKUP 恢复 $DAEMON_JSON"
    else
      rm -f "$DAEMON_JSON"; echo "[userns] 未找到备份；已移除 apply 创建的 $DAEMON_JSON"
    fi
    echo "[userns] 请重启 Docker 以完成回滚：systemctl restart docker"
    ;;
  *) echo "用法：$0 [--dry-run [outfile] | apply [--restart] | rollback]"; exit 2 ;;
esac
