#!/bin/bash
# ==============================================================================
# OpenCyberRange — Server Setup
# ==============================================================================
#
# Sets up EVERYTHING on a fresh Ubuntu/Debian server:
#   1. System packages (Docker, WireGuard, Python3, iptables-persistent)
#   2. IP forwarding
#   3. WireGuard VPN server (students connect directly to this server)
#   4. Peer Manager API (Flask app for dynamic peer registration)
#   5. VPN firewall rules (allow VPN traffic to reach Docker lab containers)
#   6. OpenCyberRange platform (backend, frontend, database, labs)
#
# USAGE:
#   sudo bash setup-range-server.sh              # Interactive menu
#   sudo bash setup-range-server.sh --install    # Full install (skip menu)
#   sudo bash setup-range-server.sh --fix        # Repair components
#   sudo bash setup-range-server.sh --status     # Check system health
#
# Or configure via environment variables before running:
#   export VPN_LISTEN_PORT=51820
#   export VPN_SERVER_ADDRESS="10.0.0.1/24"
#   export PEER_MANAGER_API_KEY="your-secret-key"
#   sudo -E bash setup-range-server.sh
#
# ==============================================================================

set -euo pipefail

# ── Colors ────────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m'

# ── Parse CLI arguments ──────────────────────────────────────────────────────
ACTION=""
select_action() {
    if [[ -n $ACTION && $ACTION != "$1" ]]; then
        printf '不能同时指定多个操作：--%s 与 --%s。未执行任何操作。\n' "$ACTION" "$1" >&2
        exit 2
    fi
    ACTION=$1
}
while [[ $# -gt 0 ]]; do
    case "$1" in
        --install|-i)   select_action install; shift ;;
        --update|-u)    select_action update; shift ;;
        --platform|-p)  select_action platform; shift ;;
        --fix|-f)       select_action fix; shift ;;
        --status|-s)    select_action status; shift ;;
        --low-resource) export LOW_RESOURCE_MODE=true; shift ;;
        --mirror)       MIRROR_REGION="${2:?--mirror 需要 cn 或 global}"; shift 2 ;;
        --server-ip)    SERVER_IP="${2:?--server-ip 需要 IPv4 地址}"; shift 2 ;;
        --help|-h)
            echo "用法: sudo bash $0 [--install|--update|--platform|--fix|--status] [--mirror cn|global] [--server-ip IPv4] [--low-resource]"
            echo ""
            echo "  --install, -i    完整安装服务器"
            echo "  --update, -u     更新平台并重建容器"
            echo "  --platform, -p   启动、停止或重启平台容器"
            echo "  --fix, -f        修复指定组件"
            echo "  --status, -s     检查系统健康状态"
            echo "  --mirror         镜像模式：cn 或 global"
            echo "  --low-resource   全新部署使用单个 API worker，跳过全量镜像预构建"
            echo "  --server-ip      指定服务器 IPv4 地址"
            echo "  --help, -h       显示帮助"
            echo "  无参数时显示交互菜单"
            exit 0
            ;;
        *) printf '未知参数：%s。请使用 --help 查看用法。\n' "$1" >&2; exit 2 ;;
    esac
done
# ── Configurable Defaults ─────────────────────────────────────────────────────
# Override any of these with environment variables before running.

VPN_ENABLED="${VPN_ENABLED:-true}"
DEPLOYMENT_MODE="${DEPLOYMENT_MODE:-internet}"
GENERATE_SELF_SIGNED="${GENERATE_SELF_SIGNED:-false}"
VPN_LISTEN_PORT="${VPN_LISTEN_PORT:-51820}"
VPN_SERVER_ADDRESS="${VPN_SERVER_ADDRESS:-10.0.0.1/24}"
VPN_INTERFACE="${VPN_INTERFACE:-wg0}"
LAB_CIDR="${LAB_CIDR:-10.100.0.0/16}"

PEER_MANAGER_PORT="${PEER_MANAGER_PORT:-5000}"
# Docker host-gateway resolves to the default bridge on a standard Linux daemon.
# Never listen on the LAN interface, even when UFW is not enabled.
peer_manager_bind() {
    local gateway
    gateway=$(docker network inspect bridge --format '{{(index .IPAM.Config 0).Gateway}}') || return 1
    [[ "$gateway" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ && "$gateway" != 0.0.0.0 ]] || return 1
    printf '%s\n' "$gateway"
}
PEER_MANAGER_DIR="${PEER_MANAGER_DIR:-/opt/ocr-peer-manager}"

resolve_peer_api_key() {
    # Generate a random API key if not provided
    PEER_MANAGER_API_KEY="${PEER_MANAGER_API_KEY:-}"

    # Reuse existing API key if Peer Manager is already configured
    if [ -z "$PEER_MANAGER_API_KEY" ] && [ -f "${PEER_MANAGER_DIR}/peer_manager.env" ]; then
        # Keep the complete value, including '=' padding. Never silently rotate a
        # missing or ambiguous deployed key, which would desynchronize the backend.
        PEER_MANAGER_API_KEY=$(awk '/^PEER_MANAGER_API_KEY=/ {n++; sub(/^PEER_MANAGER_API_KEY=/, ""); key=$0} END {if(n!=1 || !length(key)) exit 1; print key}' "${PEER_MANAGER_DIR}/peer_manager.env") || {
            printf '错误：已有对等端管理配置中缺少唯一有效的 API 密钥。请检查备份，未生成替代密钥。\n' >&2
            return 1
        }
    fi

    # If still empty, generate a new one
    if [ -z "$PEER_MANAGER_API_KEY" ]; then
        PEER_MANAGER_API_KEY="$(openssl rand -hex 32)" || return 1
        [[ $PEER_MANAGER_API_KEY =~ ^[a-f0-9]{64}$ ]] || return 1
    fi
}

# Detect the real user (even under sudo)
if [ -n "${SUDO_USER:-}" ]; then
    REAL_USER="$SUDO_USER"
    REAL_HOME=$(getent passwd "$SUDO_USER" | cut -d: -f6)
else
    REAL_USER="$(whoami)"
    REAL_HOME="$HOME"
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REPO_DIR/scripts/mirror-config.sh"
source "$REPO_DIR/scripts/compose-package.sh"
source "$REPO_DIR/scripts/platform-readiness.sh"
source "$REPO_DIR/scripts/network-address.sh"
# Informational only: diagnostics also work on a host with no default route.
PRIMARY_IFACE="${PRIMARY_IFACE:-$(ocr_default_interface || true)}"
source "$REPO_DIR/scripts/host-capacity.sh"
# Headless-friendly runtime dir (NOT ~/Desktop, absent on servers/cloud VMs).
# Override with OCR_PLATFORM_DIR; exported in phase_7 so install-platform.sh agrees.
PLATFORM_DIR="${OCR_PLATFORM_DIR:-$REAL_HOME/opencyberrange}"
source "$REPO_DIR/scripts/platform-unit.sh"
ocr_validate_runtime_dir "$PLATFORM_DIR" || exit 2

# ── Helpers ───────────────────────────────────────────────────────────────────
log()   { echo -e "${GREEN}[+]${NC} $1"; }
warn()  { echo -e "${YELLOW}[!]${NC} $1"; }
err()   { echo -e "${RED}[✗]${NC} $1"; }
info()  { echo -e "${BLUE}[·]${NC} $1"; }
header(){ echo -e "\n${CYAN}═══ $1 ═══${NC}\n"; }

die() { err "$1"; exit 1; }

# ── Root check ────────────────────────────────────────────────────────────────
if [ "$(id -u)" -ne 0 ]; then
    die "请以 root 权限运行：sudo bash $0"
fi

ocr_mirror_defaults
ocr_is_interface_name "$VPN_INTERFACE" || die 'VPN_INTERFACE 必须是有效的接口名称（最多 15 字节，以字母或数字开头）。'
if [[ -n $PRIMARY_IFACE ]]; then
    ocr_is_interface_name "$PRIMARY_IFACE" || die 'PRIMARY_IFACE 不是支持的接口名称，请核对桥接网卡。'
fi
ocr_is_ipv4_prefix "$VPN_SERVER_ADDRESS" || die 'VPN_SERVER_ADDRESS 必须是带 /1 至 /32 前缀的 IPv4 接口地址。'
ocr_is_ipv4_prefix "$LAB_CIDR" || die 'LAB_CIDR 必须是明确的 IPv4 网段，不能使用 /0 或多个地址。'
ocr_is_port "$VPN_LISTEN_PORT" || die 'VPN_LISTEN_PORT 必须是 1–65535 的十进制端口号。'
ocr_is_port "$PEER_MANAGER_PORT" || die 'PEER_MANAGER_PORT 必须是 1–65535 的十进制端口号。'
case "${LOW_RESOURCE_MODE:-false}" in true|false) ;; *) die 'LOW_RESOURCE_MODE 必须为 true 或 false' ;; esac
if [ -n "${SERVER_IP:-}" ]; then
    ocr_is_ipv4 "$SERVER_IP" || die '无效的服务器 IPv4 地址'
fi

# ── Banner ────────────────────────────────────────────────────────────────────
echo ""
echo -e "${RED}${BOLD}     ██████╗  ██████╗██████╗ ${NC}"
echo -e "${RED}${BOLD}    ██╔═══██╗██╔════╝██╔══██╗${NC}"
echo -e "${YELLOW}${BOLD}    ██║   ██║██║     ██████╔╝${NC}"
echo -e "${GREEN}${BOLD}    ██║   ██║██║     ██╔══██╗${NC}"
echo -e "${CYAN}${BOLD}    ╚██████╔╝╚██████╗██║  ██║${NC}"
echo -e "${BLUE}${BOLD}     ╚═════╝  ╚═════╝╚═╝  ╚═╝${NC}"
echo ""
echo -e "${BOLD}${MAGENTA}    ╔═══════════════════════════════════════╗${NC}"
echo -e "${BOLD}${MAGENTA}    ║${NC}${BOLD}   O p e n C y b e r R a n g e         ${MAGENTA}║${NC}"
echo -e "${BOLD}${MAGENTA}    ║${NC}${DIM}   服务器安装                         ${MAGENTA}${BOLD}║${NC}"
echo -e "${BOLD}${MAGENTA}    ╚═══════════════════════════════════════╝${NC}"
echo ""
echo -e "  ${DIM}──────────────────────────────────────────${NC}"
info "运行用户：${BOLD}$REAL_USER${NC}"
info "用户目录：${BOLD}$REAL_HOME${NC}"
info "源码目录：${BOLD}$REPO_DIR${NC}"
info "平台目录：${BOLD}$PLATFORM_DIR${NC}"
info "VPN 监听端口：${BOLD}$VPN_LISTEN_PORT${NC}"
info "VPN 服务地址：${BOLD}$VPN_SERVER_ADDRESS${NC}"
info "对等端管理端口：${BOLD}${PEER_MANAGER_PORT}${NC}（内部 API，浏览器不可访问）"
info "主网络接口：${BOLD}${PRIMARY_IFACE:-未检测到}${NC}"
echo -e "  ${DIM}──────────────────────────────────────────${NC}"
echo ""

# ==============================================================================
# PHASE FUNCTIONS
# ==============================================================================

phase_1_packages() {
    header "阶段 1 — 系统依赖"
    ocr_report_capacity "$PLATFORM_DIR"

    ocr_refresh_host_indexes apt-get || die 'APT 索引未完整刷新。请分别检查主仓库与安全仓库的连通性，保留签名验证后重试。'

    # Docker
    if command -v docker &>/dev/null; then
        log "Docker 已安装（$(docker --version)）"
    else
        info "正在安装 Docker…"
        apt-get install -y docker.io
        systemctl enable --now docker
        log "Docker 安装完成"
    fi

    ocr_report_docker_disk

    # Docker Compose (v2 plugin check)
    if docker compose version &>/dev/null; then
        log "Docker Compose 可用"
    else
        warn "未找到 Docker Compose v2，正在安装插件"
        ocr_install_compose_plugin apt-get || die '无法安装可用的 Docker Compose 插件，请检查当前发行版的软件源。'
    fi

    # Python3 (needed for Docker build and scripts)
    if command -v python3 &>/dev/null; then
        log "Python 3 已安装"
    else
        apt-get install -y python3
    fi

    # WireGuard (always installed — required for user isolation)
    if command -v wg &>/dev/null; then
        log "WireGuard 已安装"
    else
        info "正在安装 WireGuard…"
        apt-get install -y wireguard wireguard-tools
        log "WireGuard 安装完成"
    fi

    # python3-venv (for Peer Manager API)
    apt-get install -y python3-venv || die '安装 python3-venv 失败；对等端管理服务需要此包，请检查 APT 源后重试。'
    log "Python 虚拟环境组件已安装"

    # iptables-persistent (non-interactive)
    if [[ $(dpkg-query -W -f='${Status}' iptables-persistent 2>/dev/null) == 'install ok installed' ]]; then
        log "iptables-persistent 已安装"
    else
        info "正在安装 iptables-persistent…"
        DEBIAN_FRONTEND=noninteractive apt-get install -y iptables-persistent
        log "iptables-persistent 安装完成"
    fi

    # Other useful tools
    for pkg in curl rsync openssl; do
        if ! command -v "$pkg" &>/dev/null; then
            apt-get install -y "$pkg"
        fi
    done

    log "系统依赖已就绪"
}

phase_2_ip_forwarding() {
    header "阶段 2 — IP 转发"

    if [ "$(cat /proc/sys/net/ipv4/ip_forward)" = "1" ]; then
        log "IP 转发已启用"
    else
        sysctl -w net.ipv4.ip_forward=1
        log "已在当前运行环境启用 IP 转发"
    fi

    # Make persistent
    if grep -q "^net.ipv4.ip_forward=1" /etc/sysctl.conf 2>/dev/null; then
        log "IP 转发已在 sysctl.conf 中持久化"
    else
        echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf
        log "已将 IP 转发设置写入 sysctl.conf"
    fi
}

prompt_deployment_scenario() {
    header "部署场景"

    echo ""
    echo -e "  ${BOLD}学员将如何访问服务器？${NC}"
    echo ""
    echo -e "    ${CYAN}1)${NC} ${BOLD}仅限局域网${NC}"
    echo -e "       学员与服务器位于同一局域网（如教室或家庭网络）"
    echo -e "       安装 VPN 实现用户隔离；HTTPS 使用自签名证书"
    echo ""
    echo -e "    ${CYAN}2)${NC} ${BOLD}互联网或云服务器${NC}"
    echo -e "       学员从其他网络远程连接，也适用于云服务器"
    echo -e "       安装 VPN；Cloudflare 部署可选用 WSTunnel"
    echo ""
    local scenario_choice
    while true; do
        read -rp "  请选择 [1-2]：" scenario_choice || die '未收到部署场景选择，停止安装。'
        case $scenario_choice in 1|2) break ;; *) warn '请输入 1（局域网）或 2（互联网）；不会自动选择公网部署。' ;; esac
    done
    case "$scenario_choice" in
        1)
            DEPLOYMENT_MODE="local"
            GENERATE_SELF_SIGNED=true
            log "局域网模式：VPN + 自签名 HTTPS"
            info "将安装 WireGuard VPN 以隔离用户。"
            info "VPN 端点使用服务器的局域网 IP。"
            info "将生成自签名 TLS 证书。"
            ;;
        2)
            DEPLOYMENT_MODE="internet"
            log "互联网模式：VPN + 公网端点"
            info "将安装面向公网的 WireGuard VPN。"
            info ""
            info "如部署在云服务器，请在安全组或防火墙开放："
            info "  • 443/TCP   — 平台 HTTPS 页面"
            info "  • ${VPN_LISTEN_PORT}/UDP — WireGuard VPN"
            info "  • 5555/TCP  — WSTunnel（仅 Cloudflare Tunnel 需要）"
            ;;
    esac
}

phase_3_wireguard() {
    header "阶段 3 — WireGuard VPN 服务器"

    local WG_CONF="/etc/wireguard/${VPN_INTERFACE}.conf"
    local WG_KEYDIR="/etc/wireguard"

    # Never silently rotate a deployed identity after a partial restore.
    local priv="${WG_KEYDIR}/server_private.key" pub="${WG_KEYDIR}/server_public.key" derived
    if [[ -e $priv || -L $priv || -e $pub || -L $pub || -e $WG_CONF ]]; then
        [[ -f $priv && -s $priv && ! -L $priv && -f $pub && -s $pub && ! -L $pub ]] || die '已有 WireGuard 配置或密钥不完整，已停止。请从备份恢复匹配密钥，不要重新初始化。'
        derived=$(wg pubkey < "$priv") || die '无法校验已有 WireGuard 私钥，未修改文件。'
        [[ $derived == "$(<"$pub")" ]] || die 'WireGuard 公钥与私钥不匹配，请核对备份。'
        log "服务器密钥已存在"
        SERVER_PRIVKEY=$(cat "${WG_KEYDIR}/server_private.key")
        SERVER_PUBKEY=$(cat "${WG_KEYDIR}/server_public.key")
    else
        info "正在生成服务器密钥对…"
        # Contain the restrictive umask to key generation only. Left process-wide
        # it leaked into the later frontend image build, where the copied dist
        # assets (logo, JS) inherited 0600 and nginx served them 403 until an
        # Update rebuilt the image.
        ( umask 077; wg genkey | tee "${WG_KEYDIR}/server_private.key" | wg pubkey > "${WG_KEYDIR}/server_public.key" )
        chmod 600 "${WG_KEYDIR}/server_private.key"
        SERVER_PRIVKEY=$(cat "${WG_KEYDIR}/server_private.key")
        SERVER_PUBKEY=$(cat "${WG_KEYDIR}/server_public.key")
        log "服务器密钥已生成"
    fi

    if [[ -L $WG_CONF || ( -e $WG_CONF && ! -f $WG_CONF ) ]]; then
        die 'WireGuard 配置路径不是普通文件，已停止；请核对路径，不会覆盖现有配置。'
    fi
    if [ -f "$WG_CONF" ]; then
        warn "WireGuard 配置已存在于 $WG_CONF，跳过生成"
        warn "如需变更，请先备份配置和密钥并安排维护窗口；不要删除现有配置来排错。"
    else
        # Write privately; publish only the complete file and never overwrite a raced path.
        (
        umask 077
        local draft
        draft=$(mktemp "$WG_KEYDIR/.ocr-wg-XXXXXX") || exit 1
        trap 'rm -f -- "$draft"' EXIT
        cat > "$draft" <<EOF
# OpenCyberRange — WireGuard VPN Server
# Generated: $(date -Iseconds)
#
# Server public key: ${SERVER_PUBKEY}
# Students connect directly to this server to access lab containers.

[Interface]
PrivateKey = ${SERVER_PRIVKEY}
Address = ${VPN_SERVER_ADDRESS}
ListenPort = ${VPN_LISTEN_PORT}

# iptables rules: allow only VPN <-> lab traffic, block everything else
PostUp   = iptables -I FORWARD 1 -i %i -d ${LAB_CIDR} -j ACCEPT; iptables -I FORWARD 1 -o %i -s ${LAB_CIDR} -j ACCEPT; iptables -t nat -I POSTROUTING 1 -s ${LAB_CIDR} -o %i -j RETURN; iptables -t raw -I PREROUTING 1 -i %i -d ${LAB_CIDR} -j ACCEPT; iptables -A FORWARD -i %i -j DROP
PostDown = iptables -D FORWARD -i %i -d ${LAB_CIDR} -j ACCEPT; iptables -D FORWARD -o %i -s ${LAB_CIDR} -j ACCEPT; iptables -t nat -D POSTROUTING -s ${LAB_CIDR} -o %i -j RETURN; iptables -t raw -D PREROUTING -i %i -d ${LAB_CIDR} -j ACCEPT; iptables -D FORWARD -i %i -j DROP

# ── Student Peers ─────────────────────────────────────────────────────────────
# Student peers are managed dynamically by the Peer Manager API.
# Do not add them manually.
EOF

        ln -T -- "$draft" "$WG_CONF"
        )
        log "WireGuard 配置已写入 $WG_CONF"
    fi

    # Enable and start WireGuard
    systemctl enable "wg-quick@${VPN_INTERFACE}" || die '无法启用 WireGuard 开机启动，已停止安装。'
    if systemctl is-active --quiet "wg-quick@${VPN_INTERFACE}"; then
        log "WireGuard ${VPN_INTERFACE} 已运行"
    else
        info "正在启动 WireGuard ${VPN_INTERFACE}…"
        systemctl start "wg-quick@${VPN_INTERFACE}" || die 'WireGuard 启动失败，已停止安装。请检查接口配置和服务日志，不要关闭隔离规则。'
    fi
    wg show "$VPN_INTERFACE" public-key >/dev/null || die 'WireGuard 服务已启动，但无法读取指定接口状态，已停止安装。'
}

phase_4_peer_manager() {
    resolve_peer_api_key || die '无法取得对等端管理 API 密钥，已停止该阶段。'
    header "阶段 4 — 对等端管理 API"

    PEER_MANAGER_BIND=$(peer_manager_bind) || die '无法确认 Docker 默认桥接网关，不会在局域网接口启动内部管理服务。'
    mkdir -p "$PEER_MANAGER_DIR"

    # Create Python virtual environment and install Flask
    if [ ! -d "${PEER_MANAGER_DIR}/venv" ]; then
        info "正在为对等端管理服务创建 Python 虚拟环境…"
        python3 -m venv "${PEER_MANAGER_DIR}/venv"
    fi
    # A repeat install must not depend on contacting the index when Flask
    # is already usable. A broken venv is not evidence that its packages work.
    local peer_python="${PEER_MANAGER_DIR}/venv/bin/python"
    if ! "$peer_python" -c 'from flask import Flask' >/dev/null 2>&1; then
        "$peer_python" -m pip install --disable-pip-version-check --retries 2 --timeout 15 --quiet flask || die '对等端管理服务的 Flask 安装失败，请检查 PyPI 镜像或代理。'
        "$peer_python" -c 'from flask import Flask' >/dev/null || die 'Flask 安装后仍无法导入，请检查虚拟环境。'
    fi
    log "对等端管理服务的 Flask 依赖已就绪"

    # Write the Peer Manager Flask API
    cat > "${PEER_MANAGER_DIR}/peer_manager.py" <<'PYEOF'
#!/usr/bin/env python3
"""
OCR Peer Manager — WireGuard Peer Management API

A lightweight Flask API that manages WireGuard peers dynamically.
Used by the OpenCyberRange backend to register/remove student VPN peers.

Endpoints:
  GET    /peers              — List all peers
  POST   /peers              — Add a peer        { "public_key": "...", "allowed_ips": "..." }
  DELETE  /peers/<public_key> — Remove a peer

Authentication: X-API-Key header
"""

import json
import os
import subprocess
import sys
import logging
from datetime import datetime, timezone
from flask import Flask, request, jsonify

app = Flask(__name__)

API_KEY = os.environ.get("PEER_MANAGER_API_KEY", "")
WG_INTERFACE = os.environ.get("WG_INTERFACE", "wg0")

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
)
log = logging.getLogger("peer-manager")


# ── Auth ──────────────────────────────────────────────────────────────────────

def check_auth():
    """Verify the X-API-Key header."""
    if not API_KEY:
        return  # No key configured — allow all (dev mode)
    key = request.headers.get("X-API-Key", "")
    if key != API_KEY:
        return jsonify({"error": "unauthorized"}), 401


# ── Helpers ───────────────────────────────────────────────────────────────────

def wg_show():
    """Parse `wg show <iface> dump` into a list of peer dicts."""
    try:
        result = subprocess.run(
            ["wg", "show", WG_INTERFACE, "dump"],
            capture_output=True, text=True, timeout=5,
        )
        if result.returncode != 0:
            log.error("wg show failed: %s", result.stderr.strip())
            return []

        lines = result.stdout.strip().split("\n")
        if len(lines) < 2:
            return []

        peers = []
        # First line is the interface itself; remaining are peers
        for line in lines[1:]:
            parts = line.split("\t")
            if len(parts) < 8:
                continue
            peer = {
                "public_key": parts[0],
                "preshared_key": parts[1] if parts[1] != "(none)" else None,
                "endpoint": parts[2] if parts[2] != "(none)" else None,
                "allowed_ips": parts[3],
                "last_handshake": int(parts[4]) if parts[4] != "0" else None,
                "rx_bytes": int(parts[5]),
                "tx_bytes": int(parts[6]),
                "persistent_keepalive": parts[7] if parts[7] != "off" else None,
            }
            # Add human-readable handshake time
            if peer["last_handshake"]:
                peer["last_handshake_time"] = datetime.fromtimestamp(
                    peer["last_handshake"], tz=timezone.utc
                ).isoformat()
            peers.append(peer)
        return peers

    except Exception as e:
        log.exception("Error reading WireGuard state: %s", e)
        return []


def wg_add_peer(public_key: str, allowed_ips: str):
    """Add a peer via `wg set`."""
    cmd = ["wg", "set", WG_INTERFACE, "peer", public_key, "allowed-ips", allowed_ips]
    result = subprocess.run(cmd, capture_output=True, text=True, timeout=5)
    if result.returncode != 0:
        raise RuntimeError(f"wg set failed: {result.stderr.strip()}")
    # Persist to config file
    _save_config()


def wg_remove_peer(public_key: str):
    """Remove a peer via `wg set ... remove`."""
    cmd = ["wg", "set", WG_INTERFACE, "peer", public_key, "remove"]
    result = subprocess.run(cmd, capture_output=True, text=True, timeout=5)
    if result.returncode != 0:
        raise RuntimeError(f"wg set remove failed: {result.stderr.strip()}")
    _save_config()


def _save_config():
    """Persist current running WireGuard config to the conf file."""
    try:
        result = subprocess.run(
            ["wg-quick", "save", WG_INTERFACE],
            capture_output=True, text=True, timeout=5,
        )
        if result.returncode != 0:
            log.warning("wg-quick save failed: %s", result.stderr.strip())
    except Exception as e:
        log.warning("Could not save WireGuard config: %s", e)


# ── Routes ────────────────────────────────────────────────────────────────────

@app.before_request
def before_request():
    if request.path == "/health":
        return  # health check is unauthenticated
    auth_result = check_auth()
    if auth_result is not None:
        return auth_result


@app.route("/peers", methods=["GET"])
def list_peers():
    peers = wg_show()
    return jsonify({"peers": peers, "count": len(peers)})


@app.route("/peers", methods=["POST"])
def add_peer():
    data = request.get_json(force=True)
    public_key = data.get("public_key", "").strip()
    allowed_ips = data.get("allowed_ips", "").strip()

    if not public_key or not allowed_ips:
        return jsonify({"error": "public_key and allowed_ips required"}), 400

    try:
        wg_add_peer(public_key, allowed_ips)
        log.info("Added peer %s... with allowed_ips %s", public_key[:20], allowed_ips)
        return jsonify({"status": "ok", "public_key": public_key, "allowed_ips": allowed_ips}), 201
    except RuntimeError as e:
        log.error("Failed to add peer: %s", e)
        return jsonify({"error": str(e)}), 500


@app.route("/peers/<path:public_key>", methods=["DELETE"])
def remove_peer(public_key):
    public_key = public_key.strip()
    if not public_key:
        return jsonify({"error": "public_key required"}), 400

    # Check peer exists
    peers = wg_show()
    exists = any(p["public_key"] == public_key for p in peers)
    if not exists:
        return jsonify({"error": "peer not found"}), 404

    try:
        wg_remove_peer(public_key)
        log.info("Removed peer %s...", public_key[:20])
        return jsonify({"status": "ok", "public_key": public_key})
    except RuntimeError as e:
        log.error("Failed to remove peer: %s", e)
        return jsonify({"error": str(e)}), 500


@app.route("/firewall/ensure", methods=["POST"])
def ensure_firewall():
    """Ensure iptables rules allow VPN traffic to reach lab containers.
    Docker adds DROP rules that block traffic from non-bridge interfaces.
    These rules must be inserted before Docker's rules."""
    vpn_iface = WG_INTERFACE
    lab_cidr = os.environ.get("LAB_CIDR", "10.100.0.0/16")
    results = []

    rules = [
        # nat PREROUTING: exempt lab traffic from port 80/443 REDIRECT rules
        # (wstunnel REDIRECT rules catch all wg0 port 80/443 traffic;
        #  lab container traffic must bypass them)
        {"check": ["-t", "nat", "-C", "PREROUTING", "-i", vpn_iface, "-d", lab_cidr, "-p", "tcp", "--dport", "80", "-j", "ACCEPT"],
         "add":   ["-t", "nat", "-I", "PREROUTING", "1", "-i", vpn_iface, "-d", lab_cidr, "-p", "tcp", "--dport", "80", "-j", "ACCEPT"],
         "desc":  f"nat PREROUTING ACCEPT {vpn_iface} -> {lab_cidr} tcp/80 (bypass REDIRECT)"},
        {"check": ["-t", "nat", "-C", "PREROUTING", "-i", vpn_iface, "-d", lab_cidr, "-p", "tcp", "--dport", "443", "-j", "ACCEPT"],
         "add":   ["-t", "nat", "-I", "PREROUTING", "1", "-i", vpn_iface, "-d", lab_cidr, "-p", "tcp", "--dport", "443", "-j", "ACCEPT"],
         "desc":  f"nat PREROUTING ACCEPT {vpn_iface} -> {lab_cidr} tcp/443 (bypass REDIRECT)"},
        # raw PREROUTING: bypass Docker per-network DROP rules
        {"check": ["-t", "raw", "-C", "PREROUTING", "-i", vpn_iface, "-d", lab_cidr, "-j", "ACCEPT"],
         "add":   ["-t", "raw", "-I", "PREROUTING", "1", "-i", vpn_iface, "-d", lab_cidr, "-j", "ACCEPT"],
         "desc":  f"raw PREROUTING ACCEPT {vpn_iface} -> {lab_cidr}"},
        # FORWARD inbound: VPN -> lab containers
        {"check": ["-C", "FORWARD", "-i", vpn_iface, "-d", lab_cidr, "-j", "ACCEPT"],
         "add":   ["-I", "FORWARD", "1", "-i", vpn_iface, "-d", lab_cidr, "-j", "ACCEPT"],
         "desc":  f"FORWARD ACCEPT {vpn_iface} -> {lab_cidr}"},
        # FORWARD outbound: lab containers -> VPN (return traffic)
        {"check": ["-C", "FORWARD", "-o", vpn_iface, "-s", lab_cidr, "-j", "ACCEPT"],
         "add":   ["-I", "FORWARD", "1", "-o", vpn_iface, "-s", lab_cidr, "-j", "ACCEPT"],
         "desc":  f"FORWARD ACCEPT {lab_cidr} -> {vpn_iface}"},
        # nat POSTROUTING: prevent Docker auto-MASQUERADE from rewriting
        # container source IPs on return traffic through VPN
        {"check": ["-t", "nat", "-C", "POSTROUTING", "-s", lab_cidr, "-o", vpn_iface, "-j", "RETURN"],
         "add":   ["-t", "nat", "-I", "POSTROUTING", "1", "-s", lab_cidr, "-o", vpn_iface, "-j", "RETURN"],
         "desc":  f"nat POSTROUTING RETURN {lab_cidr} -> {vpn_iface} (skip MASQUERADE)"},
        # DROP all other VPN traffic (defense-in-depth — blocks home network access)
        {"check": ["-C", "FORWARD", "-i", vpn_iface, "-j", "DROP"],
         "add":   ["-A", "FORWARD", "-i", vpn_iface, "-j", "DROP"],
         "desc":  f"FORWARD DROP all other {vpn_iface} traffic"},
    ]

    for rule in rules:
        try:
            check = subprocess.run(["iptables"] + rule["check"],
                                   capture_output=True, text=True, timeout=5)
            if check.returncode != 0:
                add = subprocess.run(["iptables"] + rule["add"],
                                     capture_output=True, text=True, timeout=5)
                if add.returncode == 0:
                    log.info("Added iptables rule: %s", rule["desc"])
                    results.append({"rule": rule["desc"], "action": "added"})
                else:
                    log.warning("Failed to add rule %s: %s", rule["desc"], add.stderr.strip())
                    results.append({"rule": rule["desc"], "action": "failed", "error": add.stderr.strip()})
            else:
                results.append({"rule": rule["desc"], "action": "exists"})
        except Exception as e:
            results.append({"rule": rule["desc"], "action": "error", "error": str(e)})

    return jsonify({"status": "ok", "rules": results})


@app.route("/firewall/audit", methods=["GET"])
def firewall_audit():
    """Audit nat PREROUTING chain for correct VPN rule ordering.

    Checks that ACCEPT rules for lab traffic on ports 80/443 appear
    before any REDIRECT rules that would capture that traffic.
    """
    import re as regex

    vpn_iface = WG_INTERFACE
    lab_cidr = os.environ.get("LAB_CIDR", "10.100.0.0/16")

    try:
        result = subprocess.run(
            ["iptables", "-t", "nat", "-S", "PREROUTING"],
            capture_output=True, text=True, timeout=5
        )
        if result.returncode != 0:
            return jsonify({"status": "error", "checks": [], "rules": [],
                            "raw_output": result.stderr.strip()}), 500
        raw_output = result.stdout.strip()
    except Exception as e:
        return jsonify({"status": "error", "checks": [],
                        "rules": [], "raw_output": str(e)}), 500

    parsed_rules = []
    for line_num, line in enumerate(raw_output.split("\n"), 1):
        line = line.strip()
        if not line or line.startswith("-P"):
            continue
        rule = {"line": line_num, "raw": line}
        target_m = regex.search(r"-j\s+(\S+)", line)
        rule["target"] = target_m.group(1) if target_m else "unknown"
        proto_m = regex.search(r"-p\s+(\S+)", line)
        rule["proto"] = proto_m.group(1) if proto_m else "all"
        iface_m = regex.search(r"-i\s+(\S+)", line)
        rule["iface"] = iface_m.group(1) if iface_m else "*"
        dst_m = regex.search(r"-d\s+(\S+)", line)
        rule["destination"] = dst_m.group(1) if dst_m else "0.0.0.0/0"
        dport_m = regex.search(r"--dport\s+(\d+)", line)
        rule["dport"] = int(dport_m.group(1)) if dport_m else None
        redir_m = regex.search(r"--to-ports?\s+(\d+)", line)
        rule["redir_to"] = int(redir_m.group(1)) if redir_m else None
        parsed_rules.append(rule)

    checks = []
    overall = "ok"
    # A /24 with a similar textual prefix does not cover the configured /16.
    # Require the exact configured network; broad catch-all rules do not count.
    import ipaddress
    expected = ipaddress.IPv4Network(lab_cidr, strict=False)
    def matches_lab_network(rule):
        try:
            return ipaddress.IPv4Network(rule['destination'], strict=False) == expected
        except (KeyError, ValueError):
            return False

    for port in [80, 443]:
        accept_lines = [r["line"] for r in parsed_rules
                        if r["target"] == "ACCEPT" and r["iface"] == vpn_iface and r["proto"] == "tcp"
                        and r.get("dport") == port
                        and matches_lab_network(r)]
        redirect_lines = [r["line"] for r in parsed_rules
                          if r["target"] == "REDIRECT" and r["iface"] == vpn_iface and r["proto"] == "tcp"
                          and r.get("dport") == port]

        if not accept_lines and redirect_lines:
            checks.append({"name": f"Lab traffic ACCEPT before REDIRECT (port {port})",
                           "status": "error",
                           "detail": f"No ACCEPT rule for {lab_cidr} port {port} — REDIRECT at line {redirect_lines[0]} captures all traffic"})
            overall = "error"
        elif accept_lines and redirect_lines:
            if min(accept_lines) < min(redirect_lines):
                checks.append({"name": f"Lab traffic ACCEPT before REDIRECT (port {port})",
                               "status": "ok",
                               "detail": f"ACCEPT at line {min(accept_lines)}, REDIRECT at line {min(redirect_lines)}"})
            else:
                checks.append({"name": f"Lab traffic ACCEPT before REDIRECT (port {port})",
                               "status": "error",
                               "detail": f"REDIRECT at line {min(redirect_lines)} before ACCEPT at line {min(accept_lines)}"})
                overall = "error"
        elif not redirect_lines:
            checks.append({"name": f"Lab traffic ACCEPT before REDIRECT (port {port})",
                           "status": "ok", "detail": f"No REDIRECT rule for port {port} (no conflict)"})

    lab_accept_ports = {r["dport"] for r in parsed_rules
                        if r["target"] == "ACCEPT" and r["iface"] == vpn_iface and r["proto"] == "tcp"
                        and matches_lab_network(r)
                        and r.get("dport") in (80, 443)}
    if lab_accept_ports == {80, 443}:
        checks.append({"name": "Lab CIDR ACCEPT rules present", "status": "ok",
                        "detail": f"Found ACCEPT for {lab_cidr} on ports 80, 443"})
    else:
        missing = {80, 443} - lab_accept_ports
        checks.append({"name": "Lab CIDR ACCEPT rules present", "status": "error",
                        "detail": f"Missing ACCEPT for {lab_cidr} on port(s): {', '.join(str(p) for p in sorted(missing))}"})
        overall = "error"

    return jsonify({
        "status": overall, "checks": checks,
        "rules": [r for r in parsed_rules if r.get("iface") == vpn_iface or r["target"] in ("DOCKER", "REDIRECT")],
        "raw_output": raw_output
    })


@app.route("/port-test", methods=["POST"])
def port_test():
    """Test TCP connectivity from the host to a container IP:port.

    Runs on the host so it has direct routing to all lab networks (10.100.0.0/16).
    The backend container cannot reach lab IPs directly, so it proxies through here.
    """
    import socket as sock
    import ipaddress

    data = request.get_json(force=True) or {}
    ip = str(data.get("ip", "")).strip()
    port = data.get("port")

    # Validate IP is in lab CIDR
    try:
        addr = ipaddress.ip_address(ip)
        lab_net = ipaddress.ip_network(os.environ.get("LAB_CIDR", "10.100.0.0/16"))
        if addr not in lab_net:
            return jsonify({"error": "IP must be in the lab network"}), 400
    except ValueError:
        return jsonify({"error": "Invalid IP address"}), 400

    if not isinstance(port, int) or port < 1 or port > 65535:
        return jsonify({"error": "Port must be between 1 and 65535"}), 400

    try:
        s = sock.socket(sock.AF_INET, sock.SOCK_STREAM)
        s.settimeout(3)
        result = s.connect_ex((ip, int(port)))
        s.close()
        if result == 0:
            return jsonify({"status": "open", "ip": ip, "port": port})
        else:
            return jsonify({"status": "closed", "ip": ip, "port": port,
                            "detail": f"connect_ex returned {result}"})
    except sock.timeout:
        return jsonify({"status": "timeout", "ip": ip, "port": port})
    except Exception as e:
        return jsonify({"status": "error", "ip": ip, "port": port, "detail": str(e)})


@app.route("/health", methods=["GET"])
def health():
    return jsonify({"status": "ok", "interface": WG_INTERFACE})


if __name__ == "__main__":
    bind = os.environ.get("PEER_MANAGER_BIND", "127.0.0.1")
    port = int(os.environ.get("PEER_MANAGER_PORT", "5000"))
    log.info("Peer Manager starting on %s:%d (interface: %s)", bind, port, WG_INTERFACE)
    app.run(host=bind, port=port)
PYEOF

    chmod 644 "${PEER_MANAGER_DIR}/peer_manager.py"
    log "对等端管理 API 已写入 ${PEER_MANAGER_DIR}/peer_manager.py"

    # Write env file for Peer Manager
    (
    umask 077
    local draft_env
    draft_env=$(mktemp "$PEER_MANAGER_DIR/.peer-env-XXXXXX") || exit 1
    trap 'rm -f -- "$draft_env"' EXIT
    cat > "$draft_env" <<EOF || exit 1
PEER_MANAGER_API_KEY=${PEER_MANAGER_API_KEY}
PEER_MANAGER_BIND=${PEER_MANAGER_BIND}
PEER_MANAGER_PORT=${PEER_MANAGER_PORT}
WG_INTERFACE=${VPN_INTERFACE}
LAB_CIDR=${LAB_CIDR}
EOF
    [[ -s $draft_env ]] || exit 1
    mv -fT -- "$draft_env" "$PEER_MANAGER_DIR/peer_manager.env"
    )
    log "对等端管理环境配置已写入 ${PEER_MANAGER_DIR}/peer_manager.env"

    # Create systemd service for Peer Manager
    cat > /etc/systemd/system/ocr-peer-manager.service <<EOF
[Unit]
Description=OpenCyberRange WireGuard Peer Management API
After=network.target docker.service wg-quick@${VPN_INTERFACE}.service
Requires=docker.service
Wants=wg-quick@${VPN_INTERFACE}.service

[Service]
Type=simple
EnvironmentFile=${PEER_MANAGER_DIR}/peer_manager.env
ExecStart=${PEER_MANAGER_DIR}/venv/bin/python ${PEER_MANAGER_DIR}/peer_manager.py
Restart=on-failure
RestartSec=5

# Security hardening
NoNewPrivileges=false
ProtectSystem=strict
ReadWritePaths=/etc/wireguard

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable ocr-peer-manager.service
    systemctl restart ocr-peer-manager.service
    log "ocr-peer-manager.service 已安装并启动"
}

phase_5_firewall_rules() {
    header "阶段 5 — VPN 防火墙规则"

    # Apply the firewall rules right now
    _apply_vpn_firewall() {
        local iface="$1"
        local cidr="$2"

        # Raw PREROUTING — bypass Docker per-network DROP rules
        if ! iptables -t raw -C PREROUTING -i "$iface" -d "$cidr" -j ACCEPT 2>/dev/null; then
            iptables -t raw -I PREROUTING 1 -i "$iface" -d "$cidr" -j ACCEPT
            log "raw PREROUTING ACCEPT: ${iface} → ${cidr}"
        else
            info "raw PREROUTING 规则已存在"
        fi

        # FORWARD inbound: VPN → lab containers
        if ! iptables -C FORWARD -i "$iface" -d "$cidr" -j ACCEPT 2>/dev/null; then
            iptables -I FORWARD 1 -i "$iface" -d "$cidr" -j ACCEPT
            log "允许转发：${iface} → ${cidr}"
        else
            info "入站转发规则已存在"
        fi

        # FORWARD outbound: lab containers → VPN (return traffic)
        if ! iptables -C FORWARD -o "$iface" -s "$cidr" -j ACCEPT 2>/dev/null; then
            iptables -I FORWARD 1 -o "$iface" -s "$cidr" -j ACCEPT
            log "允许转发：${cidr} → ${iface}"
        else
            info "出站转发规则已存在"
        fi

        # NAT POSTROUTING — prevent Docker's auto-MASQUERADE from rewriting
        # source IPs on return traffic going back through the VPN tunnel.
        # Without this, Docker rewrites container IPs (10.100.x.x) to the
        # server's wg0 IP (10.0.0.1), so nmap/SSH see responses from the
        # wrong host and report "host down."
        if ! iptables -t nat -C POSTROUTING -s "$cidr" -o "$iface" -j RETURN 2>/dev/null; then
            iptables -t nat -I POSTROUTING 1 -s "$cidr" -o "$iface" -j RETURN
            log "nat POSTROUTING RETURN: ${cidr} → ${iface} (skip MASQUERADE)"
        else
            info "nat POSTROUTING RETURN 规则已存在"
        fi

        # DROP all other VPN traffic (defense-in-depth — blocks home network access)
        if ! iptables -C FORWARD -i "$iface" -j DROP 2>/dev/null; then
            iptables -A FORWARD -i "$iface" -j DROP
            log "拒绝转发：来自 ${iface} 的其他流量"
        else
            info "拒绝转发规则已存在"
        fi
    }

    _apply_vpn_firewall "$VPN_INTERFACE" "$LAB_CIDR"

    # Persist via netfilter-persistent
    netfilter-persistent save 2>/dev/null || warn "无法通过 netfilter-persistent 保存 iptables 规则"

    # Also create a systemd oneshot service that re-applies after Docker messes with iptables
    local SYSTEMD_UNIT="/etc/systemd/system/ocr-vpn-firewall.service"
    cat > "$SYSTEMD_UNIT" <<EOF
[Unit]
Description=OpenCyberRange VPN Firewall Rules
After=docker.service wg-quick@${VPN_INTERFACE}.service
Wants=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/bash -c ' \\
    iptables -t raw -C PREROUTING -i ${VPN_INTERFACE} -d ${LAB_CIDR} -j ACCEPT 2>/dev/null || \\
        iptables -t raw -I PREROUTING 1 -i ${VPN_INTERFACE} -d ${LAB_CIDR} -j ACCEPT; \\
    iptables -C FORWARD -i ${VPN_INTERFACE} -d ${LAB_CIDR} -j ACCEPT 2>/dev/null || \\
        iptables -I FORWARD 1 -i ${VPN_INTERFACE} -d ${LAB_CIDR} -j ACCEPT; \\
    iptables -C FORWARD -o ${VPN_INTERFACE} -s ${LAB_CIDR} -j ACCEPT 2>/dev/null || \\
        iptables -I FORWARD 1 -o ${VPN_INTERFACE} -s ${LAB_CIDR} -j ACCEPT; \\
    iptables -t nat -C POSTROUTING -s ${LAB_CIDR} -o ${VPN_INTERFACE} -j RETURN 2>/dev/null || \\
        iptables -t nat -I POSTROUTING 1 -s ${LAB_CIDR} -o ${VPN_INTERFACE} -j RETURN; \\
    iptables -C FORWARD -i ${VPN_INTERFACE} -j DROP 2>/dev/null || \\
        iptables -A FORWARD -i ${VPN_INTERFACE} -j DROP'

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable ocr-vpn-firewall.service
    systemctl start ocr-vpn-firewall.service || die 'VPN 防火墙服务启动失败。请检查该服务日志，平台安装未继续。'
    systemctl is-active --quiet ocr-vpn-firewall.service || die 'VPN 防火墙服务未处于活动状态，无法确认隔离规则已加载。'
    log "VPN 防火墙服务已启用并启动"
}

phase_6_firewall_ports() {
    header "阶段 6 — 防火墙"

    info "请确保服务器防火墙已开放以下端口："
    echo "  - ${VPN_LISTEN_PORT}/udp   (WireGuard VPN)"
    echo "  - 80/tcp           (HTTP — 平台前端)"
    echo "  - 443/tcp          (HTTPS — 使用 SSL 时)"
    echo "  - SSH 管理访问沿用现有规则；安装器不会扩大 SSH 放行范围。"
    echo ""

    # If ufw is active, add rules
    local ufw_state='' has_ufw=false
    if command -v ufw &>/dev/null; then
        has_ufw=true
        ufw_state=$(LC_ALL=C ufw status) || die '无法查询 UFW 状态；不将查询失败视为防火墙未启用。'
    fi
    if grep -qx 'Status: active' <<< "$ufw_state"; then
        ufw allow "${VPN_LISTEN_PORT}/udp" comment "WireGuard VPN" || die 'WireGuard UDP 端口规则未能应用，已停止安装。'
        # Allow the backend via its Docker bridge, never via the bridged LAN NIC.
        local bridge_ip
        bridge_ip=$(peer_manager_bind) || die '无法确定内部管理网关'
        ufw allow in on 'br-+' to "$bridge_ip" port "$PEER_MANAGER_PORT" proto tcp comment 'OCR internal peer API' || die '内部管理防火墙规则设置失败'
        ufw allow 80/tcp comment "HTTP" || die 'HTTP 端口规则未能应用，已停止安装。'
        ufw allow 443/tcp comment "HTTPS" || die 'HTTPS 端口规则未能应用，已停止安装。'
        log "UFW 规则已添加"
    elif [[ $has_ufw == false ]]; then
        info '未安装 UFW，跳过 UFW 配置。'
    elif grep -qx 'Status: inactive' <<< "$ufw_state"; then
        info 'UFW 未启用，跳过 UFW 配置。'
    else
        die '无法识别 UFW 状态，未继续设置或保存规则。请先在宿主机检查 sudo ufw status。'
    fi

    # Save iptables
    netfilter-persistent save || die '未能持久化当前防火墙规则。请检查 netfilter-persistent 和磁盘空间；不会报告安装成功。'
}

phase_7_platform() {
    header "阶段 7 — OpenCyberRange 平台"
    if [[ -f $PLATFORM_DIR/docker-compose.yml ]]; then
        # Do not regenerate credentials, contact an IP discovery service or override
        # saved Compose settings when resuming an already configured installation.
        if (cd "$PLATFORM_DIR" && platform_ready); then
            log "已有平台运行正常，跳过安装。如需升级，请选择“更新”。"
            return 0
        fi
        warn "已有部署未就绪，将保留密钥和数据卷，按原配置启动。"
        if ! (cd "$PLATFORM_DIR" && docker compose config --quiet && docker compose up -d --wait --wait-timeout 120 && wait_for_core_platform); then
            PLATFORM_INSTALL_FAILED=1
            err "启动失败。请在平台目录查看 docker compose ps 和 docker compose logs；不要删除数据卷或重新初始化密钥。"
            return 1
        fi
        return 0
    fi
    resolve_peer_api_key || die '无法取得对等端管理 API 密钥，已停止该阶段。'

    # Export deployment mode for install-platform.sh
    export OCR_VPN_ENABLED="true"
    export OCR_DEPLOYMENT_MODE="$DEPLOYMENT_MODE"
    # Ensure install-platform.sh uses the exact same runtime dir as this script.
    export OCR_PLATFORM_DIR="$PLATFORM_DIR"

    # WireGuard values (always populated — VPN is always installed)
    local server_pubkey=""
    server_pubkey=$(cat /etc/wireguard/server_public.key 2>/dev/null || echo "")

    if [ "$DEPLOYMENT_MODE" = "local" ]; then
        # ── Local mode: use LAN IP as VPN endpoint ───────────────────────
        local lan_ip=""
        lan_ip="${SERVER_IP:-}"
        if [ -z "$lan_ip" ]; then lan_ip=$(ocr_detect_lan_ipv4) || lan_ip=''; fi

        if [ -n "$lan_ip" ]; then
            log "检测到局域网 IP：${lan_ip}"
        else
            die '无法检测局域网 IPv4。请使用 --server-ip 指定客户端可达的服务器地址。'
        fi

        export OCR_WG_SERVER_PUBKEY="$server_pubkey"
        export OCR_WG_SERVER_ENDPOINT="${lan_ip}:${VPN_LISTEN_PORT}"
        export OCR_WG_API_KEY="$PEER_MANAGER_API_KEY"
        export OCR_WG_API_URL="http://host.docker.internal:${PEER_MANAGER_PORT}"
        export SERVER_PUBLIC_HOST="$lan_ip"
    else
        # ── Internet mode: use public IP as VPN endpoint ─────────────────
        local public_ip=""
        public_ip=${SERVER_IP:-}
        if [[ -z $public_ip ]]; then public_ip=$(ocr_detect_external_ipv4) || public_ip=''; fi

        if [ -z "$public_ip" ]; then
            warn "无法自动检测服务器公网 IP。"
            echo -e "  ${YELLOW}这通常表示服务器当前无法访问互联网。${NC}"
            echo -e "  ${YELLOW}可手动查询：curl -4 ifconfig.me${NC}"
            echo ""
            read -rp "  请输入服务器公网 IP 地址：" public_ip
            if [[ -n $public_ip ]]; then ocr_is_ipv4 "$public_ip" || die '请输入有效的 IPv4 地址。'; fi
            if [ -z "$public_ip" ]; then
                warn "未提供 IP，稍后需要手动设置 VPN 端点。"
                warn "请编辑 $PLATFORM_DIR/.env，设置 WG_SERVER_ENDPOINT=YOUR_IP:51820"
            fi
        fi

        export OCR_WG_SERVER_PUBKEY="$server_pubkey"
        export OCR_WG_SERVER_ENDPOINT="${public_ip:+${public_ip}:${VPN_LISTEN_PORT}}"
        export OCR_WG_API_KEY="$PEER_MANAGER_API_KEY"
        export OCR_WG_API_URL="http://host.docker.internal:${PEER_MANAGER_PORT}"
        export SERVER_PUBLIC_HOST="${public_ip:-localhost}"
    fi

    if [ -f "$REPO_DIR/scripts/install-platform.sh" ]; then
        info "正在运行平台安装器…"
        echo ""
        # Run directly (not via sudo -u) so SUDO_USER from the outer
        # invocation is preserved.
        if bash "$REPO_DIR/scripts/install-platform.sh" --fresh; then
            log "平台安装器已完成"
        else
            # The destination may have failed safety checks. Do not touch ownership.
            PLATFORM_INSTALL_FAILED=1
            err "平台安装失败，练习目录与服务尚未就绪。"
            err "请修复上方错误后重新运行：sudo bash scripts/setup-range-server.sh --install"
            return 1
        fi
    else
        die "install-platform.sh not found at $REPO_DIR/scripts/"
    fi
}

ensure_platform_running() {
    # Returns 0 if platform is running, 1 if not installed, 2 if user declined to start
    if [ ! -f "$PLATFORM_DIR/docker-compose.yml" ]; then
        err "平台尚未安装。"
        warn "请先在主菜单选择${BOLD}安装${NC}。"
        return 1
    fi

    cd "$PLATFORM_DIR"
    if docker compose ps backend 2>/dev/null | grep -qi "up\|running"; then
        return 0
    fi

    warn "平台容器尚未运行。"
    read -rp "  现在启动容器吗？(Y/n)：" start_choice
    if [[ "$start_choice" =~ ^[Nn]$ ]]; then
        return 2
    fi

    info "正在启动平台容器…"
    if docker compose up -d; then
        # Wait for backend to be ready
        info "正在等待后端就绪…"
        local retries=0
        while [ $retries -lt 30 ]; do
            if docker compose ps backend 2>/dev/null | grep -qi "up\|running"; then
                sleep 2  # Give it a moment to finish startup
                log "平台正在运行"
                return 0
            fi
            sleep 1
            retries=$((retries + 1))
        done
        warn "后端可能仍在启动，继续执行。"
        return 0
    else
        err "启动平台容器失败。"
        return 2
    fi
}

phase_7b_load_labs() {
    header "导入靶场"

    if ! ensure_platform_running; then
        return
    fi

    cd "$PLATFORM_DIR"

    # ── Step 1: Discover labs into the database ──────────────────────────────
    echo ""
    echo -e "  ${BOLD}步骤 1 — 扫描靶场${NC}"
    echo -e "  ${DIM}扫描靶场目录并在数据库中登记。${NC}"
    echo -e "  ${DIM}通常只需几秒。${NC}"
    echo ""
    read -rp "  现在扫描靶场吗？(Y/n)：" discover_choice
    if [[ ! "$discover_choice" =~ ^[Nn]$ ]]; then
        info "正在扫描靶场目录…"
        local script_output=""
        local script_found=false

        if docker compose exec -T backend test -f /app/app/scripts/discover_labs.py 2>/dev/null; then
            script_output=$(docker compose exec -T backend python /app/app/scripts/discover_labs.py 2>&1)
            script_found=true
        elif docker compose exec -T backend test -f /app/scripts/discover_labs.py 2>/dev/null; then
            script_output=$(docker compose exec -T backend python /app/scripts/discover_labs.py 2>&1)
            script_found=true
        fi

        if [ "$script_found" = true ]; then
            echo "$script_output"
            log "${GREEN}✓ 靶场扫描完成${NC}"
        else
            warn "容器中未找到 discover_labs.py。"
            warn "也可在管理后台扫描：管理员 → 练习 → 扫描练习"
        fi
    else
        info "已跳过。稍后可在管理后台扫描：管理员 → 练习 → 扫描练习"
    fi

    if [[ ${LOW_RESOURCE_MODE:-false} == true ]]; then
        info "轻量模式：不预构建整套镜像。"
        return 0
    fi
    # ── Step 2: Pre-build lab Docker images ──────────────────────────────────
    echo ""
    echo -e "  ${BOLD}步骤 2 — 预构建靶场镜像${NC}"
    echo -e "  ${DIM}预先构建所有靶场的 Docker 镜像，以加快学员启动速度。${NC}"
    echo -e "  ${YELLOW}  根据靶场数量，可能需要 10–60 分钟或更久。${NC}"
    echo ""
    read -rp "  现在预构建靶场镜像吗？(y/N)：" prebuild_choice
    if [[ "$prebuild_choice" =~ ^[Yy]$ ]]; then
        local prebuild_script="$REPO_DIR/scripts/prebuild-labs.sh"
        if [ -f "$prebuild_script" ]; then
            chmod +x "$prebuild_script"
            info "正在构建靶场镜像，这可能需要一些时间…"
            if bash "$prebuild_script"; then
                log "${GREEN}✓ 所有靶场镜像预构建成功${NC}"
            else
                warn "部分靶场镜像构建失败，请查看上方输出。"
                warn "这些靶场首次为学员启动时可能较慢。"
            fi
        else
            warn "在 $prebuild_script 未找到 prebuild-labs.sh"
        fi
    else
        info "已跳过。靶场将在学员首次启动时构建，首次启动可能较慢。"
        info "稍后可预构建：bash $REPO_DIR/scripts/prebuild-labs.sh"
    fi
}

run_wstunnel() {
    if [ -f "$REPO_DIR/scripts/setup-wstunnel.sh" ]; then
        bash "$REPO_DIR/scripts/setup-wstunnel.sh"
    else
        die "在 $REPO_DIR/scripts/ 未找到 setup-wstunnel.sh"
    fi
}

phase_7c_wstunnel() {
    header "WSTunnel（可选）"

    echo ""
    echo -e "  ${BOLD}是否需要 WSTunnel？${NC}"
    echo ""
    echo -e "  以下情况选择${BOLD}是${NC}："
    echo -e "    • 使用 ${BOLD}Cloudflare Tunnel${NC}（cloudflared）对外提供服务"
    echo -e "    • 服务器没有可直接访问的公网 IP，或"
    echo -e "    • 学员通过 Cloudflare 连接"
    echo ""
    echo -e "  以下情况选择${BOLD}否${NC}："
    echo -e "    • 学员直接连接服务器 IP"
    echo -e "    • 未使用 Cloudflare Tunnel"
    echo ""
    echo -e "  ${DIM}不确定时请选择否，稍后仍可在主菜单配置。${NC}"
    echo ""
    read -rp "  配置 WSTunnel 吗？(y/N)：" wstunnel_choice
    if [[ "$wstunnel_choice" =~ ^[Yy]$ ]]; then
        # Verify prerequisites before running
        if ! systemctl is-active --quiet cloudflared 2>/dev/null; then
            warn "cloudflared 服务未运行。"
            echo -e "  ${YELLOW}请先配置 Cloudflare Tunnel（cloudflared），再配置 WSTunnel。${NC}"
            echo -e "  ${YELLOW}配置 cloudflared 后，可从主菜单第 4 项运行 WSTunnel。${NC}"
            echo ""
            return
        fi
        run_wstunnel
    else
        info "已跳过。稍后可在主菜单选择第 4 项配置 WSTunnel。"
    fi
}

# Generated certificates include 127.0.0.1 in SAN. Verify the local service
# against the operator's certificate without changing the system trust store.
ocr_check_local_https() {
    curl -q --noproxy '*' --cacert "$PLATFORM_DIR/certs/selfsigned.crt" \
        --connect-timeout 3 --max-time 8 -fsS -o /dev/null https://127.0.0.1/
}

phase_7d_self_signed_cert() {
    header "阶段 7d — 自签名 TLS 证书"

    local CERT_DIR="$PLATFORM_DIR/certs"
    local crt="$CERT_DIR/selfsigned.crt" key="$CERT_DIR/selfsigned.key"
    if [[ -e $crt || -e $key || -L $crt || -L $key ]]; then
        [[ -s $crt && -s $key ]] || die 'TLS 证书或私钥缺失或为空；已保留现场，请恢复完整的匹配证书与私钥后重试。'
        if ocr_check_local_https; then
            log '已有证书验证通过，无需重新生成或重启前端。'
            return 0
        fi
        info '已保留原证书与私钥，尝试重新创建前端以加载现有证书。'
    else
        local cert_ip="${SERVER_IP:-${SERVER_PUBLIC_HOST:-}}"
        if [[ -z $cert_ip ]]; then cert_ip=$(ocr_detect_lan_ipv4) || die '无法确定证书地址，请使用 --server-ip 指定。'; fi
        OCR_CERT_DIR="$CERT_DIR" bash "$REPO_DIR/scripts/generate-self-signed-cert.sh" "$cert_ip" || die 'TLS 证书生成失败，未启用 HTTPS。'
    fi
    (cd "$PLATFORM_DIR" && docker compose up -d --no-deps --force-recreate frontend) || die '前端重建失败；请检查 docker compose logs frontend。'
    local attempt
    for attempt in {1..6}; do
        if ocr_check_local_https; then log 'HTTPS 443 已通过部署证书验证。'; return 0; fi
        if ((attempt < 6)); then sleep 1; fi
    done
    die 'HTTPS 尚未通过验证。请检查前端日志、证书与私钥；不要通过局域网明文 HTTP 提交密码。'
}

phase_8_verification() {
    header "阶段 8 — 验证"

    echo ""
    PASS=0
    FAIL=0

    check() {
        local label=$1; shift
        if "$@" &>/dev/null; then log "$label"; PASS=$((PASS + 1)); else err "$label"; FAIL=$((FAIL + 1)); fi
    }
    check_listener() { ss -H "$1" "sport = :$2" | grep -q .; }
    running_service() { docker compose -f "$PLATFORM_DIR/docker-compose.yml" ps --status running --services "$1" | grep -Fxq "$1"; }
    db_utc() { docker compose -f "$PLATFORM_DIR/docker-compose.yml" exec -T db sh -ec 'exec psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Atc "SHOW timezone"' | grep -Eiq '^(Etc/)?UTC$'; }
    configured() { grep -Eq "^${1}=.+" "$PLATFORM_DIR/.env"; }
    check "Docker 服务正在运行" systemctl is-active docker
    check "Docker Compose 可用" docker compose version
    check "IP 转发已启用" grep -qx 1 /proc/sys/net/ipv4/ip_forward

    # ── VPN checks (only if WireGuard is installed) ──
    local vpn_installed=false
    if [ -f "/etc/wireguard/${VPN_INTERFACE}.conf" ]; then
        vpn_installed=true
    fi

    if [ "$vpn_installed" = true ]; then
        check "WireGuard 配置文件存在" [ -f "/etc/wireguard/${VPN_INTERFACE}.conf" ]
        check "WireGuard 服务正在运行" systemctl is-active "wg-quick@${VPN_INTERFACE}"
        check "WireGuard 正在监听 ${VPN_LISTEN_PORT} 端口" check_listener -uln "$VPN_LISTEN_PORT"
        check "对等端管理服务正在运行" systemctl is-active ocr-peer-manager
        check "对等端管理 API 正常响应" curl -q --noproxy '*' --max-time 5 -fsS "http://$(peer_manager_bind):${PEER_MANAGER_PORT}/health"
        check "服务器密钥文件存在" [ -f /etc/wireguard/server_public.key ]
        check "VPN 防火墙服务已启用" systemctl is-enabled ocr-vpn-firewall
        check "VPN 防火墙服务已启动" systemctl is-active --quiet ocr-vpn-firewall
        check "iptables raw PREROUTING 规则存在" iptables -t raw -C PREROUTING -i "${VPN_INTERFACE}" -d "${LAB_CIDR}" -j ACCEPT
        check "iptables FORWARD 入站规则存在" iptables -C FORWARD -i "${VPN_INTERFACE}" -d "${LAB_CIDR}" -j ACCEPT
        check "iptables FORWARD 出站规则存在" iptables -C FORWARD -o "${VPN_INTERFACE}" -s "${LAB_CIDR}" -j ACCEPT
        check "iptables NAT 跳过 MASQUERADE 规则存在" iptables -t nat -C POSTROUTING -s "${LAB_CIDR}" -o "${VPN_INTERFACE}" -j RETURN
        check "iptables VPN 非靶场流量丢弃规则存在" iptables -C FORWARD -i "${VPN_INTERFACE}" -j DROP
    else
        info "VPN 未安装，跳过 WireGuard 检查"
    fi

    # ── Platform checks ──
    if [ -f "$PLATFORM_DIR/docker-compose.yml" ]; then
        check "运行环境配置文件存在" test -f "$PLATFORM_DIR/.env"
        check "后端容器正在运行" running_service backend
        check "前端容器正在运行" running_service frontend
        check "数据库容器正在运行" running_service db
        check "PostgreSQL 时区为 UTC" db_utc
        check "后端时区配置有效" docker compose -f "$PLATFORM_DIR/docker-compose.yml" exec -T backend python3 -c 'import os, zoneinfo; zoneinfo.ZoneInfo(os.environ.get("TZ", "UTC"))'
        check "后端 API 健康检查正常" curl -q --noproxy '*' --max-time 5 -fsS http://127.0.0.1:8000/health
        if ! docker image inspect opencyberrange/rangebox:lite >/dev/null 2>&1; then info '未发现可选 RangeBox 镜像（不影响核心平台）。'; fi
    else
        check "平台部署配置存在：$PLATFORM_DIR/docker-compose.yml" false
    fi
    if [[ -f $PLATFORM_DIR/.env ]]; then
        local key
        for key in JWT_SECRET DATABASE_URL; do check ".env 已配置 $key" configured "$key"; done
        if [[ $vpn_installed == true ]]; then
            for key in WG_SERVER_ENDPOINT WG_SERVER_PUBLIC_KEY WG_API_KEY WG_ENCRYPTION_KEY; do check ".env 已配置 $key" configured "$key"; done
        fi
    fi

    # ── WSTunnel (optional — only check if service exists) ──
    if systemctl list-unit-files 2>/dev/null | grep -q 'ocr-wstunnel'; then
        check "WSTunnel 服务正在运行"   systemctl is-active ocr-wstunnel
        check "WSTunnel 正在监听 8443 端口" check_listener -tln 8443
    fi

    # ── HTTPS (optional — only check if certs exist) ──
    if [ -f "$PLATFORM_DIR/certs/selfsigned.crt" ]; then
        check "自签名 TLS 证书存在" test -f "$PLATFORM_DIR/certs/selfsigned.crt"
        check "HTTPS 443 端口响应且证书验证通过" 'ocr_check_local_https'
    fi

    echo ""
    echo -e "${CYAN}─────────────────────────────────────────${NC}"
    echo -e "  检查结果：${GREEN}${PASS} 项通过${NC}，${RED}${FAIL} 项失败${NC}"
    echo -e "${CYAN}─────────────────────────────────────────${NC}"
    echo ""

    if [ "$FAIL" -gt 0 ]; then
        warn "部分检查失败，请查看上方输出。"
    fi
}

show_summary() {
    echo ""
    echo -e "${GREEN}${BOLD}     ██████╗  ██████╗██████╗ ${NC}"
    echo -e "${GREEN}${BOLD}    ██╔═══██╗██╔════╝██╔══██╗${NC}"
    echo -e "${GREEN}${BOLD}    ██║   ██║██║     ██████╔╝${NC}"
    echo -e "${GREEN}${BOLD}    ██║   ██║██║     ██╔══██╗${NC}"
    echo -e "${GREEN}${BOLD}    ╚██████╔╝╚██████╗██║  ██║${NC}"
    echo -e "${GREEN}${BOLD}     ╚═════╝  ╚═════╝╚═╝  ╚═╝${NC}"
    echo ""
    echo -e "${BOLD}${GREEN}    ╔═══════════════════════════════════════╗${NC}"
    echo -e "${BOLD}${GREEN}    ║${NC}${BOLD}   安装完成                             ${GREEN}${BOLD}║${NC}"
    echo -e "${BOLD}${GREEN}    ╚═══════════════════════════════════════╝${NC}"
    echo ""

    SERVER_PUBKEY=$(cat /etc/wireguard/server_public.key 2>/dev/null || echo "<尚未生成>")
    echo -e "  ${DIM}──────────────────────────────────────────${NC}"
    if [ "$DEPLOYMENT_MODE" = "local" ]; then
        echo -e "  ${BOLD}部署模式${NC}           : ${CYAN}局域网（VPN + 自签名 HTTPS）${NC}"
    else
        echo -e "  ${BOLD}部署模式${NC}           : ${CYAN}互联网 / 云端（VPN + 公网入口）${NC}"
    fi
    echo -e "  ${BOLD}服务器公钥${NC}         : ${CYAN}${SERVER_PUBKEY}${NC}"
    echo -e "  ${BOLD}对等端管理密钥${NC}     : ${DIM}（保存在 ${PEER_MANAGER_DIR}/peer_manager.env）${NC}"
    echo -e "  ${BOLD}对等端管理地址${NC}     : ${CYAN}http://${PEER_MANAGER_BIND:-$(peer_manager_bind || echo unavailable)}:${PEER_MANAGER_PORT}${NC}"
    echo -e "  ${DIM}──────────────────────────────────────────${NC}"
    echo ""
    echo -e "  ${BOLD}${MAGENTA}后续步骤：${NC}"
    echo -e "    ${CYAN}1.${NC} 检查 VPN：${DIM}sudo wg show${NC}"
    local access_host=${SERVER_PUBLIC_HOST:-${SERVER_IP:-}}
    if [[ -n $access_host && $access_host != localhost && $access_host != 127.* ]]; then
        printf '    2. 从客户端访问已验证的 HTTPS 入口：https://%s/setup\n' "$access_host"
    else
        printf '    2. 从客户端使用可达的服务器地址访问已验证的 HTTPS 入口 /setup；不要使用客户端自己的 localhost。\n'
    fi
    echo -e "    ${CYAN}3.${NC} 核对证书并完成管理员初始化后，再将平台地址告知学员。"
    echo ""
    echo -e "  ${DIM}WireGuard 配置：/etc/wireguard/${VPN_INTERFACE}.conf${NC}"
    echo -e "  ${DIM}防火墙服务：ocr-vpn-firewall.service${NC}"

    echo -e "  ${DIM}平台目录：$PLATFORM_DIR${NC}"
    echo ""
}

# ==============================================================================
# INTERACTIVE MENUS
# ==============================================================================

show_main_menu() {
    # Show quick platform status indicator
    local platform_status running service count=0
    if [ -f "$PLATFORM_DIR/docker-compose.yml" ]; then
        if running=$(docker compose -f "$PLATFORM_DIR/docker-compose.yml" ps --status running --services 2>/dev/null); then
            for service in db backend frontend; do
                if grep -Fxq "$service" <<< "$running"; then count=$((count + 1)); fi
            done
            case $count in
                3) platform_status="${GREEN}● 核心容器运行中（健康状态见状态检查）${NC}" ;;
                0) platform_status="${RED}● 核心容器已停止${NC}" ;;
                *) platform_status="${YELLOW}● 部分核心容器运行中（$count/3）${NC}" ;;
            esac
        else
            platform_status="${YELLOW}● 无法查询容器状态${NC}"
        fi
    else
        platform_status="${YELLOW}● 未安装${NC}"
    fi
    echo -e "  ${DIM}平台状态：${platform_status}${NC}"
    echo ""

    echo -e "  ${BOLD}请选择操作：${NC}"
    echo ""
    echo -e "    ${CYAN}1)${NC} ${BOLD}安装${NC}    — 完整部署服务器"
    echo -e "    ${CYAN}2)${NC} ${BOLD}更新${NC}    — 更新平台并重建容器"
    echo -e "    ${CYAN}3)${NC} ${BOLD}导入靶场${NC} — 发现靶场并预构建镜像"
    echo -e "    ${CYAN}4)${NC} ${BOLD}WSTunnel${NC} — 配置 Cloudflare Tunnel VPN"
    echo -e "    ${CYAN}5)${NC} ${BOLD}平台管理${NC} — 启动、停止或重启容器"
    echo -e "    ${CYAN}6)${NC} ${BOLD}故障修复${NC} — 修复指定组件"
    echo -e "    ${CYAN}7)${NC} ${BOLD}状态检查${NC} — 检查系统健康状态"
    echo -e "    ${CYAN}8)${NC} ${BOLD}退出${NC}"
    echo ""
    local choice
    while true; do
        read -rp "  请选择 [1-8]：" choice || choice=8
        case "$choice" in
            1) ACTION="install" ;;
            2) ACTION="update" ;;
            3) ACTION="load_labs" ;;
            4) ACTION="wstunnel" ;;
            5) ACTION="platform" ;;
            6) ACTION="fix" ;;
            7) ACTION="status" ;;
            8) echo ""; log "再见！"; exit 0 ;;
            *) warn "无效选项，请输入 1–8。"; continue ;;
        esac
        return 0
    done
}

run_fix_menu() {
    echo ""
    echo -e "  ${BOLD}请选择要修复的组件：${NC}"
    echo ""
    echo -e "    ${CYAN}1)${NC} 系统软件包 — 重新安装依赖"
    echo -e "    ${CYAN}2)${NC} WireGuard — 重启 VPN"
    echo -e "    ${CYAN}3)${NC} 对等端管理 — 重建 Python 环境并重启服务"
    echo -e "    ${CYAN}4)${NC} 防火墙 — 重新应用 VPN iptables 规则"
    echo -e "    ${CYAN}5)${NC} 平台 — 重新运行平台安装器"
    echo -e "    ${CYAN}6)${NC} 全部修复"
    echo -e "    ${CYAN}7)${NC} 返回主菜单"
    echo ""
    read -rp "  请选择 [1-7]：" fix_choice || fix_choice=""
    case "$fix_choice" in
        1) phase_1_packages ;;
        2) phase_2_ip_forwarding; phase_3_wireguard ;;
        3) phase_4_peer_manager ;;
        4) phase_5_firewall_rules; phase_6_firewall_ports ;;
        5) phase_7_platform ;;
        6)
            phase_1_packages
            phase_2_ip_forwarding
            phase_3_wireguard
            phase_4_peer_manager
            phase_5_firewall_rules
            phase_6_firewall_ports
            phase_7_platform
            ;;
        7) return ;;
        *)
            warn "无效选项，返回主菜单。"
            return
            ;;
    esac
    phase_8_verification
}

# ==============================================================================
# MAIN DISPATCH
# ==============================================================================

run_platform_menu() {
    if [ ! -f "$PLATFORM_DIR/docker-compose.yml" ]; then
        err "平台尚未安装。"
        warn "请先在主菜单选择${BOLD}安装${NC}。"
        return
    fi

    cd "$PLATFORM_DIR"

    # Show current container status
    echo ""
    echo -e "  ${BOLD}容器状态：${NC}"
    echo ""
    docker compose ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}" 2>/dev/null || \
        docker compose ps 2>/dev/null || \
        warn "无法获取容器状态。"
    echo ""

    echo -e "  ${BOLD}平台操作：${NC}"
    echo ""
    echo -e "    ${CYAN}1)${NC} ${BOLD}启动${NC} — 启动全部容器"
    echo -e "    ${CYAN}2)${NC} ${BOLD}停止${NC} — 停止全部容器"
    echo -e "    ${CYAN}3)${NC} ${BOLD}重启${NC} — 重启全部容器"
    echo -e "    ${CYAN}4)${NC} ${BOLD}日志${NC} — 查看近期后端日志"
    echo -e "    ${CYAN}5)${NC} ${BOLD}返回${NC} — 返回主菜单"
    echo ""
    read -rp "  请选择 [1-5]：" platform_choice || platform_choice=""
    case "$platform_choice" in
        1)
            info "正在启动平台容器…"
            docker compose config --quiet && docker compose up -d --wait --wait-timeout 120 && wait_for_core_platform && log "平台已启动并通过核心就绪检查" || { err "平台启动或就绪检查失败，请查看服务状态和日志。"; return 1; }
            ;;
        2)
            info "正在停止平台容器…"
            docker compose down && log "平台已停止" || { err "平台停止失败"; return 1; }
            ;;
        3)
            info "正在重启平台容器…"
            # Validate first: an invalid configuration must not take running services down.
            docker compose config --quiet && docker compose up -d --force-recreate --wait --wait-timeout 120 && wait_for_core_platform && log "平台已重启并通过核心就绪检查" || { err "平台重启或就绪检查失败，请查看服务状态和日志。"; return 1; }
            ;;
        4)
            info "近期后端日志（最后 50 行）："
            echo ""
            docker compose logs --tail=50 backend 2>&1
            ;;
        5) return ;;
        *)
            warn "无效选项，返回主菜单。"
            return
            ;;
    esac
}

run_update() {
    header "更新 — 平台"

    if [ ! -f "$PLATFORM_DIR/docker-compose.yml" ]; then
        err "在 $PLATFORM_DIR 未找到已有安装"
        warn "请核对 OCR_PLATFORM_DIR；更新不会初始化空目录。"
        return 1
    fi

    info "正在备份并更新平台…"
    OCR_PLATFORM_DIR="$PLATFORM_DIR" bash "$REPO_DIR/scripts/install-platform.sh" --update || die "更新未完成，请检查备份与安装日志。"
    log "平台更新已完成"
}

run_action() {
    case "$ACTION" in
        install)
            # Ask first: EOF/cancellation must not install packages or enable routing.
            prompt_deployment_scenario
            phase_1_packages
            phase_2_ip_forwarding
            phase_3_wireguard
            phase_4_peer_manager
            phase_5_firewall_rules
            phase_6_firewall_ports
            phase_7_platform
            phase_7b_load_labs
            if [ "$DEPLOYMENT_MODE" = "internet" ]; then
                phase_7c_wstunnel
            fi
            if [ "${GENERATE_SELF_SIGNED:-false}" = true ]; then
                phase_7d_self_signed_cert
            fi
            phase_8_verification
            (( FAIL == 0 )) || die '安装后的状态检查未全部通过，请按上方失败项排查。'
            show_summary
            ;;
        update)
            run_update
            ;;
        load_labs)
            phase_7b_load_labs
            ;;
        wstunnel)
            run_wstunnel
            ;;
        platform)
            run_platform_menu
            ;;
        fix)
            run_fix_menu
            ;;
        status)
            phase_8_verification
            ;;
        *)
            die "Unknown action: $ACTION"
            ;;
    esac
}

# If a CLI flag was provided, run once and exit
if [ -n "$ACTION" ]; then
    run_action
    if [[ $ACTION == status ]]; then (( FAIL == 0 )) || exit 1; fi
else
    # Interactive mode — loop back to the menu after each action
    while true; do
        ACTION=""
        show_main_menu
        # Preserve errexit inside the action; catch the child status only in the
        # menu process (using `if run_action` would disable errexit in functions).
        set +e
        (set -e; run_action)
        action_rc=$?
        set -e
        if ((action_rc != 0)); then warn "操作未完成（退出码 $action_rc），请检查上方提示。"; fi
        echo ""
        read -rp "  按回车返回菜单…" _
        echo ""
    done
fi
