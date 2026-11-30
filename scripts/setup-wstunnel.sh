#!/bin/bash
# ==============================================================================
# OpenCyberRange — WSTunnel Setup for VPN over Cloudflare Tunnel
# ==============================================================================
#
# This script sets up wstunnel to wrap WireGuard UDP traffic inside WebSocket
# connections, allowing it to traverse Cloudflare Tunnel (which only supports TCP).
#
# Architecture:
#   Student WireGuard -> wstunnel client (UDP->WebSocket) -> Cloudflare Tunnel
#   -> wstunnel server (WebSocket->UDP) -> WireGuard server (localhost:51820)
#
# USAGE:
#   sudo bash setup-wstunnel.sh
#
# PREREQUISITES:
#   - WireGuard already running on UDP 51820
#   - Cloudflare Tunnel (cloudflared) already configured and running
#   - A DNS record or hostname available for VPN traffic (e.g. vpn.yourdomain.com)
#
# ==============================================================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# Configuration
WSTUNNEL_VERSION="10.5.2"
WSTUNNEL_PORT=8443
WSTUNNEL_BIND="127.0.0.1"
WIREGUARD_PORT=51820
INSTALL_DIR="/usr/local/bin"
SERVICE_NAME="ocr-wstunnel"

log() { echo -e "$1"; }
error_exit() { log "${RED}错误：$1${NC}"; exit 1; }

# ── Pre-flight checks ─────────────────────────────────────────────────────────

log "${CYAN}=== OpenCyberRange WSTunnel 配置 ===${NC}"
log ""

# Must run as root
if [ "$EUID" -ne 0 ]; then
    error_exit "请使用 sudo 运行此脚本：sudo bash $0"
fi

# Check WireGuard is running
if ! ss -ulnp | grep -q ":${WIREGUARD_PORT}"; then
    error_exit "WireGuard 未监听 UDP ${WIREGUARD_PORT} 端口，请先启动 WireGuard。"
fi
log "${GREEN}✓ WireGuard 正在监听 UDP ${WIREGUARD_PORT}${NC}"

# Check cloudflared is running
if ! systemctl is-active --quiet cloudflared; then
    error_exit "cloudflared 服务未运行，请先启动。"
fi
log "${GREEN}✓ cloudflared 服务正在运行${NC}"

# Check cloudflared config exists
CLOUDFLARED_CONFIG="/etc/cloudflared/config.yml"
if [ ! -f "$CLOUDFLARED_CONFIG" ]; then
    error_exit "未找到 Cloudflare Tunnel 配置文件：$CLOUDFLARED_CONFIG"
fi
log "${GREEN}✓ 已找到 cloudflared 配置文件${NC}"

# ── Step 1: Install wstunnel binary ───────────────────────────────────────────

log ""
log "${BLUE}步骤 1：安装 wstunnel v${WSTUNNEL_VERSION}…${NC}"

ARCH=$(uname -m)
case "$ARCH" in
    x86_64)  ARCH_SUFFIX="amd64" ;;
    aarch64) ARCH_SUFFIX="arm64" ;;
    *)       error_exit "不支持的处理器架构：$ARCH" ;;
esac

# Check if already installed at correct version
if command -v wstunnel &> /dev/null; then
    CURRENT_VERSION=$(wstunnel --version 2>&1 | grep -oP '[\d.]+' || echo "unknown")
    if [ "$CURRENT_VERSION" = "$WSTUNNEL_VERSION" ]; then
        log "${GREEN}✓ wstunnel v${WSTUNNEL_VERSION} 已安装${NC}"
    else
        log "${YELLOW}正在将 wstunnel 从 v${CURRENT_VERSION} 升级到 v${WSTUNNEL_VERSION}${NC}"
    fi
fi

# Download if not the right version
if ! command -v wstunnel &> /dev/null || [ "$CURRENT_VERSION" != "$WSTUNNEL_VERSION" ]; then
    DOWNLOAD_URL="https://github.com/erebe/wstunnel/releases/download/v${WSTUNNEL_VERSION}/wstunnel_${WSTUNNEL_VERSION}_linux_${ARCH_SUFFIX}.tar.gz"
    TMP_DIR=$(mktemp -d)

    log "正在从 ${DOWNLOAD_URL} 下载…"
    if ! curl -sL "$DOWNLOAD_URL" -o "$TMP_DIR/wstunnel.tar.gz"; then
        # Try using pre-downloaded copy
        if [ -f "/tmp/wstunnel" ]; then
            log "${YELLOW}下载失败，改用预先下载的可执行文件${NC}"
            cp /tmp/wstunnel "$INSTALL_DIR/wstunnel"
        else
            error_exit "下载 wstunnel 失败"
        fi
    else
        tar -xzf "$TMP_DIR/wstunnel.tar.gz" -C "$TMP_DIR/"
        cp "$TMP_DIR/wstunnel" "$INSTALL_DIR/wstunnel"
    fi

    chmod +x "$INSTALL_DIR/wstunnel"
    rm -rf "$TMP_DIR"

    log "${GREEN}✓ wstunnel 已安装到 ${INSTALL_DIR}/wstunnel${NC}"
fi

# Verify
"$INSTALL_DIR/wstunnel" --version

# ── Step 2: Create systemd service ────────────────────────────────────────────

log ""
log "${BLUE}步骤 2：创建 systemd 服务…${NC}"

cat > "/etc/systemd/system/${SERVICE_NAME}.service" << EOF
[Unit]
Description=OpenCyberRange WSTunnel - WebSocket to WireGuard UDP relay
Documentation=https://github.com/erebe/wstunnel
After=network.target
After=wg-quick@wg0.service
Wants=network-online.target

[Service]
Type=simple
ExecStart=${INSTALL_DIR}/wstunnel server \\
    --restrict-to 127.0.0.1:${WIREGUARD_PORT} \\
    ws://${WSTUNNEL_BIND}:${WSTUNNEL_PORT}
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal
SyslogIdentifier=ocr-wstunnel

# Security hardening
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
EOF

log "${GREEN}✓ 服务文件已创建：/etc/systemd/system/${SERVICE_NAME}.service${NC}"

# ── Step 3: Update Cloudflare tunnel config ───────────────────────────────────

log ""
log "${BLUE}步骤 3：更新 Cloudflare Tunnel 配置…${NC}"

# Detect the hostname from existing config
EXISTING_HOSTNAME=$(grep -oP 'hostname:\s*\K\S+' "$CLOUDFLARED_CONFIG" | head -1)
if [ -z "$EXISTING_HOSTNAME" ]; then
    error_exit "无法从 cloudflared 配置中识别主机名"
fi

# Derive the VPN hostname from the existing hostname
# e.g., labs.attackanddefend.com -> vpn.attackanddefend.com
DOMAIN=$(echo "$EXISTING_HOSTNAME" | sed 's/^[^.]*\.//')
VPN_HOSTNAME="vpn.${DOMAIN}"

log "识别到的域名：${DOMAIN}"
log "VPN 主机名：${VPN_HOSTNAME}"

# Check if VPN ingress already exists
if grep -q "$VPN_HOSTNAME" "$CLOUDFLARED_CONFIG"; then
    log "${YELLOW}⚠ cloudflared 配置中已有 VPN 主机名，跳过添加${NC}"
else
    # Backup config
    cp "$CLOUDFLARED_CONFIG" "${CLOUDFLARED_CONFIG}.bak.$(date +%Y%m%d_%H%M%S)"
    log "✓ 配置文件已备份"

    # Insert the VPN ingress rule BEFORE the catch-all rule
    # The catch-all rule (- service: http_status:404) must remain last
    python3 << PYEOF
import yaml, sys, shutil

config_path = "${CLOUDFLARED_CONFIG}"

with open(config_path, 'r') as f:
    config = yaml.safe_load(f)

if 'ingress' not in config:
    print("错误：配置文件中没有 ingress 规则")
    sys.exit(1)

# Check if VPN rule already exists
for rule in config['ingress']:
    if rule.get('hostname') == "${VPN_HOSTNAME}":
        print("VPN 规则已存在，跳过添加")
        sys.exit(0)

# Insert VPN rule before the catch-all (last rule)
vpn_rule = {
    'hostname': '${VPN_HOSTNAME}',
    'service': 'ws://${WSTUNNEL_BIND}:${WSTUNNEL_PORT}'
}

# Insert before the last rule (catch-all)
config['ingress'].insert(-1, vpn_rule)

with open(config_path, 'w') as f:
    yaml.dump(config, f, default_flow_style=False, sort_keys=False)

print("VPN ingress 规则已添加")
PYEOF

    log "${GREEN}✓ Cloudflare Tunnel 配置已更新${NC}"
fi

# ── Step 4: Enable and start services ─────────────────────────────────────────

log ""
log "${BLUE}步骤 4：启动服务…${NC}"

systemctl daemon-reload
systemctl enable "${SERVICE_NAME}"
systemctl start "${SERVICE_NAME}"

# Verify wstunnel is running
sleep 2
if systemctl is-active --quiet "${SERVICE_NAME}"; then
    log "${GREEN}✓ ${SERVICE_NAME} 服务正在运行${NC}"
else
    log "${RED}✗ ${SERVICE_NAME} 启动失败，请检查：journalctl -u ${SERVICE_NAME}${NC}"
    exit 1
fi

# Restart cloudflared to pick up new config
log "正在重启 cloudflared 以应用新的 ingress 规则…"
systemctl restart cloudflared

sleep 3
if systemctl is-active --quiet cloudflared; then
    log "${GREEN}✓ cloudflared 已重启${NC}"
else
    log "${RED}✗ cloudflared 重启失败，请检查：journalctl -u cloudflared${NC}"
    log "${YELLOW}正在恢复备份配置…${NC}"
    LATEST_BACKUP=$(ls -t ${CLOUDFLARED_CONFIG}.bak.* 2>/dev/null | head -1)
    if [ -n "$LATEST_BACKUP" ]; then
        cp "$LATEST_BACKUP" "$CLOUDFLARED_CONFIG"
        systemctl restart cloudflared
    fi
    exit 1
fi

# ── Step 5: Verify ────────────────────────────────────────────────────────────

log ""
log "${BLUE}步骤 5：验证配置…${NC}"

# Check wstunnel is listening
if ss -tlnp | grep -q ":${WSTUNNEL_PORT}"; then
    log "${GREEN}✓ wstunnel 正在监听 ${WSTUNNEL_BIND}:${WSTUNNEL_PORT}${NC}"
else
    log "${RED}✗ wstunnel 未监听 ${WSTUNNEL_PORT} 端口${NC}"
fi

# Check WireGuard is still running
if ss -ulnp | grep -q ":${WIREGUARD_PORT}"; then
    log "${GREEN}✓ WireGuard 正在监听 UDP ${WIREGUARD_PORT}${NC}"
else
    log "${RED}✗ WireGuard 未监听${NC}"
fi

# Check cloudflared
if systemctl is-active --quiet cloudflared; then
    log "${GREEN}✓ cloudflared 正在运行${NC}"
else
    log "${RED}✗ cloudflared 未运行${NC}"
fi

# ── Summary ───────────────────────────────────────────────────────────────────

log ""
log "${GREEN}========================================${NC}"
log "${GREEN}WSTunnel 配置完成！${NC}"
log "${GREEN}========================================${NC}"
log ""
log "${BOLD}连接链路：${NC}"
log "  学员 WireGuard"
log "    -> wstunnel 客户端（本机，UDP -> WebSocket）"
log "    -> Cloudflare Tunnel (${VPN_HOSTNAME})"
log "    -> wstunnel 服务端（${WSTUNNEL_BIND}:${WSTUNNEL_PORT}，WebSocket -> UDP）"
log "    -> WireGuard (localhost:${WIREGUARD_PORT})"
log ""
log "${BOLD}服务管理：${NC}"
log "  wstunnel:    systemctl {start|stop|status} ${SERVICE_NAME}"
log "  cloudflared: systemctl {start|stop|status} cloudflared"
log "  wireguard:   systemctl {start|stop|status} wg-quick@wg0"
log ""
log "${CYAN}${BOLD}重要：还需在 Cloudflare 控制台完成设置：${NC}"
log ""
log "  请在 Cloudflare 中为 ${BOLD}${VPN_HOSTNAME}${NC} 创建 DNS 记录"
log ""
log "  路径：Cloudflare 控制台 -> ${DOMAIN} -> DNS -> 添加记录"
log "    类型：    CNAME"
log "    名称：    vpn"
log "    目标：    ${EXISTING_HOSTNAME}"
log "    代理：    开启（橙色云朵）"
log ""
log "  然后打开 ${DOMAIN} 的网络设置"
log "    确认已启用 WebSockets（通常默认开启）"
log ""
log "${BOLD}学员端配置：${NC}"
log "  学员需要在自己的设备上运行 wstunnel 客户端。"
log "  完整操作步骤请参阅文档。"
log ""
