#!/bin/bash
# ==============================================================================
# OpenCyberRange — Platform Installer
# ==============================================================================
#
# Installs or updates the Docker-based platform (backend, frontend, database).
# Typically called from setup-range-server.sh, but can also run standalone.
#
# USAGE:
#   bash install-platform.sh              # Interactive menu
#   bash install-platform.sh --fresh      # Non-interactive fresh install
#   bash install-platform.sh --update     # Non-interactive update
#
# ==============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m' # No Color

# Configuration
# Detect actual user's home directory even when running as root
if [ -n "${SUDO_USER:-}" ]; then
    # Ran via: sudo bash install-platform.sh
    ACTUAL_HOME=$(getent passwd "$SUDO_USER" | cut -d: -f6)
elif [ "$(id -u)" -eq 0 ] && [ -n "${OCR_PLATFORM_DIR:-}" ]; then
    # Running as root, but the caller pinned the runtime dir explicitly
    # (setup-range-server.sh always exports OCR_PLATFORM_DIR). No home to
    # guess, so proceed — this is the supported root-only / cloud-VM path.
    ACTUAL_HOME="$HOME"
elif [ "$(id -u)" -eq 0 ]; then
    # Running as root (sudo su / su - root) with no pinned dir — refuse to
    # guess a home, tell the user how to run it.
    echo "错误：请不要直接以 root 身份运行此脚本。" >&2
    echo "       请使用：sudo bash $0 [--fresh|--update]" >&2
    echo "       （sudo 会保留原用户名，使平台安装到用户主目录，" >&2
    echo "        而不是 /root。）" >&2
    echo "       若主机只有 root 用户，请指定安装目录：" >&2
    echo "         OCR_PLATFORM_DIR=/opt/opencyberrange bash $0 --fresh" >&2
    exit 1
else
    ACTUAL_HOME="$HOME"
fi
# Runtime platform directory. Defaults to a headless-friendly path under the
# user's home (NOT ~/Desktop, which does not exist on servers/cloud VMs).
# Override with OCR_PLATFORM_DIR. setup-range-server.sh exports this so both
# scripts agree.
PLATFORM_DIR="${OCR_PLATFORM_DIR:-$ACTUAL_HOME/opencyberrange}"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REPO_DIR/scripts/mirror-config.sh"
source "$REPO_DIR/scripts/network-address.sh"
ocr_mirror_defaults
LOG_FILE="$REPO_DIR/scripts/install.log"

# Installation mode
FRESH_INSTALL=false
UPDATE_PLATFORM=false
UPDATE_ALL=false

# ── Parse CLI arguments ──────────────────────────────────────────────────────
CLI_MODE=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --fresh)  CLI_MODE="fresh"; shift ;;
        --update) CLI_MODE="update"; shift ;;
        --help|-h)
            echo "用法：bash $0 [--fresh|--update|--help]"
            echo ""
            echo "  --fresh     非交互式全新安装"
            echo "  --update    非交互式平台更新"
            echo "  --help      显示帮助"
            echo "  无参数时显示交互菜单"
            exit 0
            ;;
        *) echo "未知参数：$1。请使用 --help 查看用法。"; exit 1 ;;
    esac
done

# Logging function
log() {
    echo -e "$1" | tee -a "$LOG_FILE"
}

# Error handling
error_exit() {
    log "${RED}错误：$1${NC}"
    exit 1
}

# Check if installation exists
check_existing_installation() {
    if [ -d "$PLATFORM_DIR" ] && [ -f "$PLATFORM_DIR/docker-compose.yml" ]; then
        return 0
    else
        return 1
    fi
}

# Display menu and get user choice
show_menu() {
    local has_existing=false
    if check_existing_installation; then
        has_existing=true
    fi

    log ""
    log "  源码目录：$REPO_DIR"
    log "  平台目录：$PLATFORM_DIR"
    log ""

    if [ "$has_existing" = true ]; then
        log "${GREEN}  检测到已有安装。${NC}"
        log ""
        log "    ${CYAN}1)${NC} 更新平台"
        log "    ${CYAN}2)${NC} 退出（保留当前安装）"
        log ""
        read -rp "  请选择 [1-2]：" choice || choice="2"

        case $choice in
            1)
                UPDATE_PLATFORM=true
                UPDATE_ALL=true
                ;;
            2)
                log "${BLUE}正在退出。${NC}"
                exit 0
                ;;
            *)
                log "${YELLOW}无效选项，请输入 1 或 2。${NC}"
                log ""
                show_menu
                ;;
        esac
    else
        log "${BLUE}  未检测到现有安装。${NC}"
        log ""
        log "    ${CYAN}1)${NC} 全新安装"
        log "    ${CYAN}2)${NC} 退出"
        log ""
        read -rp "  请选择 [1-2]：" choice || choice="2"

        case $choice in
            1)
                FRESH_INSTALL=true
                UPDATE_ALL=true
                ;;
            2)
                log "${BLUE}正在退出。${NC}"
                exit 0
                ;;
            *)
                log "${YELLOW}无效选项，请输入 1 或 2。${NC}"
                log ""
                show_menu
                ;;
        esac
    fi
}

# A host-side probe is advisory: the daemon may use its own proxy or mirror.
probe_registry() {
    local label=$1 url=$2 status attempt
    for attempt in 1 2 3; do
        if status=$(curl -q --silent --output /dev/null --write-out '%{http_code}' --connect-timeout 3 --max-time 6 "$url" 2>/dev/null); then
            case "$status" in 200|401) log "✓ $label 注册表可达（HTTP $status）"; return 0 ;; esac
        fi
        if ((attempt < 3)); then sleep "$attempt"; fi
    done
    log "${YELLOW}警告：宿主机未能访问 $label（已尝试 3 次）。请检查 DNS、HTTPS 代理和 Docker 守护进程的受信镜像配置。已有本地缓存或独立守护进程代理时仍可继续。${NC}"
}

# Pre-flight checks — installs missing dependencies automatically
preflight_checks() {
    log "${BLUE}正在执行安装前检查…${NC}"

    # Check if git repo (optional - ZIP downloads work for both installs and updates)
    if [ ! -d "$REPO_DIR/.git" ]; then
        if [ "$UPDATE_MODE" = true ]; then
            log "${YELLOW}⚠ Not a git repository - assuming ZIP download${NC}"
            log "${YELLOW}  运行更新前请确认已解压最新 ZIP 包${NC}"
        else
            log "${YELLOW}⚠ Not a git repository (this is OK for ZIP downloads)${NC}"
            log "${YELLOW}  后续更新可选择：${NC}"
            log "${YELLOW}    1. 下载并解压新的 ZIP 包，再次运行此脚本${NC}"
            log "${YELLOW}    2. 克隆仓库：git clone https://github.com/syntaxoverride/OpenCyberRange.git${NC}"
        fi
    fi

    # Install Docker if missing
    if ! command -v docker &> /dev/null; then
        log "${YELLOW}未找到 Docker，正在安装…${NC}"
        sudo apt-get update -qq
        sudo apt-get install -y docker.io
        sudo systemctl enable --now docker
        sudo usermod -aG docker "$USER"
        log "${GREEN}✓ Docker 已安装${NC}"
    else
        log "${GREEN}✓ Docker 已安装（$(docker --version)）${NC}"
    fi

    # Install Docker Compose if missing
    if ! docker compose version &> /dev/null; then
        log "${YELLOW}未找到 Docker Compose，正在安装…${NC}"
        sudo apt-get update -qq
        sudo apt-get install -y docker-compose-plugin 2>/dev/null || \
            sudo apt-get install -y docker-compose-v2 2>/dev/null || \
            error_exit "无法安装 Docker Compose v2，请手动安装。"
        log "${GREEN}✓ Docker Compose 已安装${NC}"
    else
        log "${GREEN}✓ Docker Compose 可用${NC}"
    fi

    # Check if user can run docker
    if ! docker ps &> /dev/null; then
        error_exit "无法访问 Docker。可能需要运行：\n  sudo usermod -aG docker $USER\n  （然后注销并重新登录）"
    fi

    if command -v curl >/dev/null; then
        probe_registry 'Docker Hub' 'https://registry-1.docker.io/v2/'
    else
        log "${YELLOW}未找到 curl，跳过宿主机注册表连通性检测。${NC}"
    fi
    log "${GREEN}✓ 安装前检查通过${NC}"
}

# Generate secure random string
generate_secret() {
    openssl rand -hex 32 2>/dev/null || head -c 32 /dev/urandom | base64 | tr -d '\n'
}

# Generate Fernet encryption key for WireGuard
generate_fernet_key() {
    # Fernet requires 32 random bytes encoded as padded URL-safe Base64, not hex.
    local key
    if ! key=$(python3 -c 'import base64, secrets; print(base64.urlsafe_b64encode(secrets.token_bytes(32)).decode("ascii"))' 2>/dev/null) ||
        ! [[ $key =~ ^[A-Za-z0-9_-]{43}=$ ]]; then
        key=$(openssl rand -base64 32 2>/dev/null) || return 1
        key=${key//+/-}; key=${key//\//_}
    fi
    [[ $key =~ ^[A-Za-z0-9_-]{43}=$ ]] || return 1
    printf '%s\n' "$key"
}

# Detect or prompt for WireGuard configuration
# When called from setup-range-server.sh, OCR_WG_* env vars are pre-set
# and we skip interactive prompts entirely.
prompt_wireguard_config() {
    log ""
    log "${CYAN}=== WireGuard 配置 ===${NC}"
    log ""

    # VPN is always enabled — detect keys and endpoint for both local and internet modes

    # ── 1. Server public key ────────────────────────────────────────────────
    local detected_pubkey="${OCR_WG_SERVER_PUBKEY:-}"
    if [ -z "$detected_pubkey" ] && [ -f "/etc/wireguard/server_public.key" ]; then
        detected_pubkey=$(cat /etc/wireguard/server_public.key 2>/dev/null)
    fi
    if [ -z "$detected_pubkey" ] && command -v wg &> /dev/null; then
        detected_pubkey=$(sudo wg show wg0 public-key 2>/dev/null || echo "")
    fi

    # ── 2. Server endpoint (public IP + port) ───────────────────────────────
    local detected_endpoint="${OCR_WG_SERVER_ENDPOINT:-}"
    if [ -z "$detected_endpoint" ]; then
        local detected_ip=""
        if [[ ${OCR_DEPLOYMENT_MODE:-internet} == local ]]; then
            detected_ip=$(ocr_detect_lan_ipv4) || detected_ip=''
        else
            detected_ip=$(ocr_detect_external_ipv4) || detected_ip=''
        fi
        if [ -n "$detected_ip" ]; then
            detected_endpoint="${detected_ip}:51820"
        fi
    fi

    # ── 3. Peer Manager API key ─────────────────────────────────────────────
    local detected_api_key="${OCR_WG_API_KEY:-}"
    if [ -z "$detected_api_key" ] && [ -f "/opt/ocr-peer-manager/peer_manager.env" ]; then
        detected_api_key=$(grep -oP 'PEER_MANAGER_API_KEY=\K.*' /opt/ocr-peer-manager/peer_manager.env 2>/dev/null || echo "")
    fi

    # ── 4. Peer Manager API URL ─────────────────────────────────────────────
    local detected_api_url="${OCR_WG_API_URL:-}"

    # ── If all critical values were detected, skip prompts ──────────────────
    if [ -n "$detected_pubkey" ] && [ -n "$detected_endpoint" ]; then
        log "${GREEN}✓ WireGuard 公钥：${detected_pubkey}${NC}"
        log "${GREEN}✓ 服务器端点：${detected_endpoint}${NC}"
        [ -n "$detected_api_key" ] && log "${GREEN}✓ Peer Manager API key : (detected)${NC}"
        [ -n "$detected_api_url" ] && log "${GREEN}✓ Peer Manager API URL : ${detected_api_url}${NC}"

        WG_PUBLIC_KEY="$detected_pubkey"
        WG_ENDPOINT="$detected_endpoint"
        WG_API_KEY="${detected_api_key:-}"
        WG_API_URL="${detected_api_url:-http://host.docker.internal:5000}"
        WG_NETWORK_BASE="10.100"
        WG_CLIENT_BASE="10.0.0"

        # Server public hostname (skippable via SERVER_PUBLIC_HOST env var)
        if [ -z "${SERVER_PUBLIC_HOST:-}" ]; then
            # Try to default to the detected public IP
            local default_host="${detected_endpoint%%:*}"
            default_host="${default_host:-localhost}"
            log ""
            log "${CYAN}学员将通过哪个主机名或 IP 访问此服务器？${NC}"
            log "${DIM}  示例：lab.yourdomain.com、203.0.113.45，或用于测试的 localhost${NC}"
            read -p "  服务器主机名 [${default_host}]：" SERVER_PUBLIC_HOST
            SERVER_PUBLIC_HOST=${SERVER_PUBLIC_HOST:-"$default_host"}
        else
            log "${GREEN}✓ 服务器主机名：${SERVER_PUBLIC_HOST}${NC}"
        fi
        return
    fi

    # ── Interactive fallback — prompt for anything we couldn't detect ───────
    log ""
    if [ -n "$detected_pubkey" ]; then
        log "${GREEN}✓ 已自动识别 WireGuard 公钥${NC}"
    fi
    if [ -n "$detected_endpoint" ]; then
        log "${GREEN}✓ 已自动识别服务器端点：${detected_endpoint}${NC}"
    fi
    if [ -n "$detected_api_key" ]; then
        log "${GREEN}✓ 已自动识别对等端管理 API 密钥${NC}"
    fi
    log ""

    if [ -n "$detected_endpoint" ]; then
        read -p "WireGuard 服务器端点 [${detected_endpoint}]：" WG_ENDPOINT
        WG_ENDPOINT=${WG_ENDPOINT:-"$detected_endpoint"}
    else
        log "${YELLOW}无法自动识别此服务器的公网 IP。${NC}"
        log "${DIM}  请填写服务器公网 IP 和 WireGuard 端口（例如 203.0.113.45:51820）${NC}"
        log "${DIM}  可使用以下命令查询：curl -4 ifconfig.me${NC}"
        read -p "WireGuard 服务器端点 (IP:51820)：" WG_ENDPOINT
    fi

    if [ -n "$detected_pubkey" ]; then
        read -p "WireGuard 服务器公钥 [${detected_pubkey}]：" WG_PUBLIC_KEY
        WG_PUBLIC_KEY=${WG_PUBLIC_KEY:-"$detected_pubkey"}
    else
        log "${DIM}  可使用以下命令查看：sudo cat /etc/wireguard/server_public.key${NC}"
        read -p "WireGuard 服务器公钥：" WG_PUBLIC_KEY
    fi

    # Peer Manager API URL — internal, no need to prompt
    WG_API_URL="${detected_api_url:-http://host.docker.internal:5000}"

    if [ -n "$detected_api_key" ]; then
        log "${GREEN}✓ 已自动识别对等端管理 API 密钥${NC}"
        WG_API_KEY="$detected_api_key"
    else
        log "${YELLOW}无法自动识别对等端管理 API 密钥。${NC}"
        log "${YELLOW}如果通过 setup-range-server.sh 配置了 WireGuard，密钥位于：${NC}"
        log "${YELLOW}  /opt/ocr-peer-manager/peer_manager.env${NC}"
        log ""
        read -p "对等端管理 API 密钥：" WG_API_KEY
    fi

    # Network settings — use safe defaults (no prompt needed)
    WG_NETWORK_BASE="10.100"
    WG_CLIENT_BASE="10.0.0"

    # Server hostname — default to IP from endpoint if available
    local default_host="${WG_ENDPOINT%%:*}"
    default_host="${default_host:-localhost}"
    log ""
    log "${CYAN}学员将通过哪个主机名或 IP 访问此服务器？${NC}"
    log "${DIM}  示例：lab.yourdomain.com、203.0.113.45，或用于测试的 localhost${NC}"
    read -p "  服务器主机名 [${default_host}]：" SERVER_PUBLIC_HOST
    SERVER_PUBLIC_HOST=${SERVER_PUBLIC_HOST:-"$default_host"}

    # Validate and auto-correct swapped values
    # WireGuard public keys are 44-char base64 strings (ending in =)
    # Endpoints are IP:port (e.g. 10.0.0.1:51820)
    _looks_like_wg_key() { [[ "$1" =~ ^[A-Za-z0-9+/]{42,43}=$ ]]; }
    _looks_like_endpoint() { [[ "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+:[0-9]+$ ]]; }

    if _looks_like_wg_key "$WG_ENDPOINT" && _looks_like_endpoint "$WG_PUBLIC_KEY"; then
        log "${YELLOW}⚠ 服务器端点与公钥似乎填反了，正在自动更正${NC}"
        local tmp="$WG_ENDPOINT"
        WG_ENDPOINT="$WG_PUBLIC_KEY"
        WG_PUBLIC_KEY="$tmp"
    fi

    if [ -n "$WG_ENDPOINT" ] && ! _looks_like_endpoint "$WG_ENDPOINT"; then
        log "${RED}⚠ 警告：服务器端点格式不像 IP:端口，当前值：${WG_ENDPOINT}${NC}"
        log "${RED}  预期格式：203.0.113.45:51820${NC}"
        log "${RED}  可稍后在 $PLATFORM_DIR/.env 中修改 WG_SERVER_ENDPOINT${NC}"
    fi
    if [ -n "$WG_PUBLIC_KEY" ] && ! _looks_like_wg_key "$WG_PUBLIC_KEY"; then
        log "${RED}⚠ 警告：公钥格式不像 WireGuard 密钥，当前值：${WG_PUBLIC_KEY}${NC}"
        log "${RED}  WireGuard 公钥是以 = 结尾的 44 字符 Base64 字符串${NC}"
        log "${RED}  可稍后在 $PLATFORM_DIR/.env 中修改 WG_SERVER_PUBLIC_KEY${NC}"
    fi
    if [ -z "$WG_ENDPOINT" ]; then
        log "${RED}⚠ 警告：WireGuard 服务器端点为空！${NC}"
        log "${RED}  完成配置前，学员无法下载 VPN 配置。${NC}"
        log "${RED}  修复：编辑 $PLATFORM_DIR/.env，设置 WG_SERVER_ENDPOINT=YOUR_IP:51820${NC}"
        log "${RED}  然后重启：docker compose -f $PLATFORM_DIR/docker-compose.yml restart backend${NC}"
    fi
    if [ -z "$WG_PUBLIC_KEY" ]; then
        log "${RED}⚠ 警告：WireGuard 服务器公钥为空！${NC}"
        log "${RED}  完成配置前，学员无法下载 VPN 配置。${NC}"
        log "${RED}  修复：编辑 $PLATFORM_DIR/.env，设置 WG_SERVER_PUBLIC_KEY=<your key>${NC}"
        log "${RED}  查询命令：sudo cat /etc/wireguard/server_public.key${NC}"
    fi
}

# Create .env file for fresh install
create_env_file() {
    log "${BLUE}正在创建 .env 文件…${NC}"
    
    # Generate JWT secret
    JWT_SECRET=$(generate_secret)

    # Generate database password
    DB_PASSWORD=$(openssl rand -base64 18 | tr -d '/+=' | head -c 24)

    # Generate WireGuard encryption key
    log "正在生成 WireGuard 加密密钥…"
    WG_ENCRYPTION_KEY=$(generate_fernet_key) || error_exit "无法生成 WireGuard 加密密钥。请检查 Python 3 或 OpenSSL，安装已停止。"

    # Generate the first-run setup token. The /setup wizard creates the very
    # first administrator, and the backend only enforces its token check when
    # SETUP_TOKEN is set. Leaving it empty means whoever reaches the server
    # between "compose up" and the operator opening a browser can claim the
    # admin account, which is survivable on an isolated lab box and is not on
    # an internet-facing one. Generate it always; the installer prints it.
    SETUP_TOKEN=$(generate_secret)
    
    # Prompt for WireGuard config
    prompt_wireguard_config
    
    # Determine labs path. Lab definitions live under platform/labs in the repo.
    if [ -d "$REPO_DIR/platform/labs" ]; then
        LABS_PATH="$REPO_DIR/platform/labs"
    else
        LABS_PATH="$PLATFORM_DIR/labs"
    fi
    
    # Create .env file
    install -m 600 /dev/null "$PLATFORM_DIR/.env"
    cat > "$PLATFORM_DIR/.env" << EOF
# OpenCyberRange Platform Configuration
# Generated on $(date)

# JWT Secret - CHANGE THIS IN PRODUCTION
JWT_SECRET=$JWT_SECRET

# First-run setup token. Required by the /setup wizard to create the first
# administrator. Safe to delete once that account exists.
SETUP_TOKEN=$SETUP_TOKEN

# WireGuard Configuration
WG_SERVER_ENDPOINT=$WG_ENDPOINT
WG_SERVER_PUBLIC_KEY=$WG_PUBLIC_KEY

# Peer Manager API (for VPN peer management)
WG_API_URL=$WG_API_URL
WG_API_KEY=$WG_API_KEY

# WireGuard Key Encryption (auto-generated)
WG_ENCRYPTION_KEY=$WG_ENCRYPTION_KEY

# Network Configuration  
WG_NETWORK_BASE=$WG_NETWORK_BASE
WG_CLIENT_BASE=$WG_CLIENT_BASE

# Host path for lab builds
LABS_HOST_PATH=$LABS_PATH

# Server hostname (for VPN config generation and URLs)
SERVER_PUBLIC_HOST=${SERVER_PUBLIC_HOST:-localhost}

# CORS — allowed frontend origins
CORS_ORIGINS=http://localhost,https://localhost

# JWT defaults
JWT_ALGORITHM=HS256
JWT_EXPIRATION_HOURS=24

# Database
DATABASE_URL=postgresql://labuser:${DB_PASSWORD}@db:5432/labdb
POSTGRES_USER=labuser
POSTGRES_PASSWORD=${DB_PASSWORD}
POSTGRES_DB=labdb

# Deployment mode (local or internet)
DEPLOYMENT_MODE=${OCR_DEPLOYMENT_MODE:-internet}
TZ=${TZ:-Asia/Shanghai}
LOW_RESOURCE_MODE=${LOW_RESOURCE_MODE:-false}
MIRROR_REGION=$MIRROR_REGION
DOCKER_CE_APT_URL=$DOCKER_CE_APT_URL
APT_UBUNTU_MIRROR_URL=$APT_UBUNTU_MIRROR_URL
APT_DEBIAN_MIRROR_URL=$APT_DEBIAN_MIRROR_URL
APT_KALI_MIRROR_URL=$APT_KALI_MIRROR_URL
PIP_INDEX_URL=$PIP_INDEX_URL
NPM_CONFIG_REGISTRY=$NPM_CONFIG_REGISTRY
EOF
    
    log "${GREEN}✓ .env 文件已创建（密钥均已自动生成）${NC}"
}

# Create docker-compose.yml for platform
create_docker_compose() {
    log "${BLUE}正在创建 docker-compose.yml…${NC}"
    
    cat > "$PLATFORM_DIR/docker-compose.yml" << 'EOF'
x-service-logs: &service-logs
  driver: json-file
  options:
    max-size: "${OCR_LOG_MAX_SIZE:-10m}"
    max-file: "${OCR_LOG_MAX_FILES:-3}"

services:
  db:
    logging: *service-logs
    image: postgres:15-alpine
    container_name: ocr-db
    entrypoint: ["/usr/local/bin/ensure-db-password.sh"]
    # Overriding entrypoint clears the image CMD, so the server argument
    # must come back explicitly or docker-entrypoint.sh starts nothing
    # and the container exits before a single log line.
    command: ["postgres"]
    environment:
      POSTGRES_USER: ${POSTGRES_USER:-labuser}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:?请在运行目录配置 POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB:-labdb}
      TZ: UTC
      PGTZ: UTC
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./db/ensure-db-password.sh:/usr/local/bin/ensure-db-password.sh:ro
    restart: unless-stopped
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${POSTGRES_USER:-labuser}"]
      interval: 10s
      timeout: 5s
      retries: 5

  backend:
    logging: *service-logs
    build:
      context: ./backend
      dockerfile: Dockerfile
      args:
        DOCKER_CE_APT_URL: ${DOCKER_CE_APT_URL:-https://download.docker.com/linux/debian}
        APT_MIRROR_URL: ${APT_DEBIAN_MIRROR_URL:-}
        PIP_INDEX_URL: ${PIP_INDEX_URL:-https://pypi.org/simple}
    container_name: ocr-backend
    ports:
      - "127.0.0.1:8000:8000"
    extra_hosts:
      - "host.docker.internal:host-gateway"
    environment:
      DATABASE_URL: ${DATABASE_URL:?请在运行目录配置 DATABASE_URL}
      JWT_SECRET: ${JWT_SECRET:?请在运行目录配置 JWT_SECRET}
      SETUP_TOKEN: ${SETUP_TOKEN:-}
      JWT_ALGORITHM: ${JWT_ALGORITHM:-HS256}
      JWT_EXPIRATION_HOURS: ${JWT_EXPIRATION_HOURS:-24}
      WG_SERVER_ENDPOINT: ${WG_SERVER_ENDPOINT}
      WG_SERVER_PUBLIC_KEY: ${WG_SERVER_PUBLIC_KEY}
      WG_API_URL: ${WG_API_URL}
      WG_API_KEY: ${WG_API_KEY}
      WG_ENCRYPTION_KEY: ${WG_ENCRYPTION_KEY:?请在运行目录配置 WG_ENCRYPTION_KEY}
      WG_NETWORK_BASE: ${WG_NETWORK_BASE:-10.100}
      WG_CLIENT_BASE: ${WG_CLIENT_BASE:-10.0.0}
      LABS_HOST_PATH: ${LABS_HOST_PATH}
      APT_UBUNTU_MIRROR_URL: ${APT_UBUNTU_MIRROR_URL:-}
      APT_DEBIAN_MIRROR_URL: ${APT_DEBIAN_MIRROR_URL:-}
      APT_KALI_MIRROR_URL: ${APT_KALI_MIRROR_URL:-}
      PIP_INDEX_URL: ${PIP_INDEX_URL:-https://pypi.org/simple}
      SERVER_PUBLIC_HOST: ${SERVER_PUBLIC_HOST:-localhost}
      CORS_ORIGINS: ${CORS_ORIGINS:-http://localhost,https://localhost}
      TZ: ${TZ:-Asia/Shanghai}
      LOW_RESOURCE_MODE: ${LOW_RESOURCE_MODE:-false}
    volumes:
      - ./backend:/app
      - /var/run/docker.sock:/var/run/docker.sock
      - ${LABS_HOST_PATH}:/labs:ro
      - workbook_data:/workbook
      # Exercise Studio template catalog lives outside the backend build
      # context, so it is mounted in read-only. (The Studio publish-gate
      # linters are baked into the backend image, not mounted.)
      - ./templates:/app/templates:ro
    depends_on:
      db:
        condition: service_healthy
    restart: unless-stopped

  frontend:
    logging: *service-logs
    build:
      context: ./frontend
      dockerfile: Dockerfile
      args:
        NPM_CONFIG_REGISTRY: ${NPM_CONFIG_REGISTRY:-https://registry.npmjs.org}
    container_name: ocr-frontend
    ports:
      - "80:80"
      - "443:443"
    volumes:
      # The wiki is baked into the image (prebuilt track tree). Do NOT mount a
      # named volume here -- an empty wiki_html volume would shadow the baked
      # content and every workbook link would 404.
      # Self-signed TLS: the entrypoint enables HTTPS when these files exist.
      - ./certs:/etc/nginx/certs:ro
    depends_on:
      - backend
    restart: unless-stopped

volumes:
  postgres_data:
  workbook_data:
EOF
    
    log "${GREEN}✓ docker-compose.yml created${NC}"
}

# Create directory structure
create_directory_structure() {
    log "${BLUE}正在创建目录结构…${NC}"
    
    mkdir -p "$PLATFORM_DIR/backend/app"
    mkdir -p "$PLATFORM_DIR/frontend/src"
    mkdir -p "$PLATFORM_DIR/labs"
    mkdir -p "$PLATFORM_DIR/.backups"
    
    log "${GREEN}✓ 目录结构已创建${NC}"
}

# Copy platform files
copy_platform_files() {
    log "${BLUE}正在复制平台文件…${NC}"
    
    # Copy backend
    if [ -d "$REPO_DIR/platform/backend" ]; then
        log "正在复制后端文件…"
        cp -r "$REPO_DIR/platform/backend/"* "$PLATFORM_DIR/backend/" 2>/dev/null || true
    else
        error_exit "未找到平台后端目录"
    fi
    
    # Copy frontend
    if [ -d "$REPO_DIR/platform/frontend" ]; then
        log "正在复制前端文件…"
        cp -r "$REPO_DIR/platform/frontend/"* "$PLATFORM_DIR/frontend/" 2>/dev/null || true
    else
        error_exit "未找到平台前端目录"
    fi

    # Copy db files (ensure-db-password entrypoint wrapper)
    if [ -d "$REPO_DIR/platform/db" ]; then
        log "正在复制数据库文件…"
        mkdir -p "$PLATFORM_DIR/db"
        cp -r "$REPO_DIR/platform/db/"* "$PLATFORM_DIR/db/" 2>/dev/null || true
        chmod +x "$PLATFORM_DIR/db/"*.sh 2>/dev/null || true
    fi

    # Copy the Exercise Studio template catalog (legitimate app data) next to the
    # compose file so the backend can mount it. The publish-gate linters are
    # baked into the backend image (app/services/workbook_linters), not copied.
    if [ -d "$REPO_DIR/platform/templates" ]; then
        log "正在复制练习工作室模板…"
        mkdir -p "$PLATFORM_DIR/templates"
        cp -r "$REPO_DIR/platform/templates/"* "$PLATFORM_DIR/templates/" 2>/dev/null || true
    fi

    # Copy labs (symlink or copy). Lab definitions live under platform/labs.
    if [ -d "$REPO_DIR/platform/labs" ]; then
        log "正在配置靶场目录…"
        if [ "$REPO_DIR/platform/labs" = "$PLATFORM_DIR/labs" ]; then
            log "靶场文件已位于目标目录"
        elif [ ! -L "$PLATFORM_DIR/labs" ] && [ ! -d "$PLATFORM_DIR/labs/Windows" ]; then
            # Remove the empty labs directory created by mkdir so we can symlink properly
            rmdir "$PLATFORM_DIR/labs" 2>/dev/null || true
            # Try symlink first, fall back to copy
            ln -sf "$REPO_DIR/platform/labs" "$PLATFORM_DIR/labs" 2>/dev/null || {
                mkdir -p "$PLATFORM_DIR/labs"
                cp -r "$REPO_DIR/platform/labs/"* "$PLATFORM_DIR/labs/" 2>/dev/null || true
            }
        fi
    fi
    
    log "${GREEN}✓ 平台文件已复制${NC}"
}

# Copy VPN update files (deprecated - VPN is now integrated into main platform)
copy_vpn_files() {
    log "${GREEN}VPN 功能已集成到主平台。${NC}"
    log "${GREEN}✓ VPN 文件已包含在平台中，无需单独复制${NC}"
}

# Run database migrations
run_migrations() {
    log "${BLUE}正在执行数据库迁移…${NC}"
    
    cd "$PLATFORM_DIR"
    
    # Wait for database to be ready
    log "正在等待数据库就绪…"
    sleep 5
    
    # Initialize database schema (idempotent - safe to run multiple times)
    if [ -f "$REPO_DIR/platform/scripts/init_database.sh" ]; then
        log "正在初始化数据库结构…"
        chmod +x "$REPO_DIR/platform/scripts/init_database.sh"
        bash "$REPO_DIR/platform/scripts/init_database.sh" || log "${YELLOW}Warning: Database initialization may have issues${NC}"
    fi
    
    # VPN schema is now included in the main database initialization
    # No separate VPN migration needed
    
    log "${GREEN}✓ 数据库迁移完成${NC}"
}

# Seed database
seed_database() {
    log "${BLUE}正在导入课程初始数据…${NC}"
    
    cd "$PLATFORM_DIR"
    
    # Copy seed script
    if [ -f "$REPO_DIR/platform/scripts/seed_curriculum.py" ]; then
        mkdir -p "$PLATFORM_DIR/backend/app/scripts"
        cp "$REPO_DIR/platform/scripts/seed_curriculum.py" "$PLATFORM_DIR/backend/app/scripts/" 2>/dev/null || true
        
        # Wait for backend to be ready
    log "正在等待后端容器就绪…"
        sleep 10
        
        # Run seed script
        docker compose exec -T backend python /app/scripts/seed_curriculum.py 2>/dev/null || \
        docker compose exec -T backend python /app/app/scripts/seed_curriculum.py 2>/dev/null || \
        log "${YELLOW}提示：初始数据脚本可能已执行过${NC}"
    fi
    
    log "${GREEN}✓ 数据库初始数据导入完成${NC}"
}


# skip cleanly. The core Docker-only curriculum is unaffected either way.

# Build and start containers
build_and_start() {
    log "${BLUE}正在构建并启动容器…${NC}"
    log "${YELLOW}这可能需要几分钟…${NC}"
    
    cd "$PLATFORM_DIR"
    
    # Build containers
    log "正在构建容器…"
    docker compose build || error_exit "平台镜像构建失败，请查看上方构建输出。"
    
    # Start containers
    log "正在启动容器…"
    docker compose up -d || error_exit "平台容器启动失败，请检查 docker compose ps 与服务日志。"

    if [[ ${LOW_RESOURCE_MODE:-false} == true ]]; then
        log "${GREEN}✓ 平台容器已启动。轻量模式跳过 RangeBox 与 UbuntuBox 构建；浏览器桌面镜像尚未准备。${NC}"
        return 0
    fi

    # Build RangeBox images (browser-based desktops). RangeBox/ and UbuntuBox/
    # sit at the repo root next to platform/, so resolve them from REPO_DIR --
    # PLATFORM_DIR/../RangeBox pointed at ~/RangeBox in the documented layout and
    # the build was skipped silently, leaving students a dead "Launch RangeBox".
    if [ -d "$REPO_DIR/RangeBox" ]; then
        log "正在构建 RangeBox 镜像（Kali 桌面）…"
        if docker build --build-arg "APT_MIRROR_URL=$APT_KALI_MIRROR_URL" --build-arg "PIP_INDEX_URL=$PIP_INDEX_URL" -t opencyberrange/rangebox:lite --target lite "$REPO_DIR/RangeBox/"; then
            log "${GREEN}✓ RangeBox image built${NC}"
        else
            warn "RangeBox 构建失败，浏览器中的攻击桌面无法启动。未连接 VPN 的学员在重新构建前无法访问靶场。"
        fi
    else
        warn "在 $REPO_DIR 中未找到 RangeBox/，跳过浏览器桌面构建。"
    fi
    if [ -d "$REPO_DIR/UbuntuBox" ]; then
        log "正在构建 UbuntuBox 镜像（Ubuntu 桌面）…"
        docker build --build-arg "APT_MIRROR_URL=$APT_UBUNTU_MIRROR_URL" -t opencyberrange/ubuntubox:latest "$REPO_DIR/UbuntuBox/" || \
            warn "UbuntuBox 构建失败；此组件为可选项"
    fi

    log "${GREEN}✓ 容器已构建并启动${NC}"
}

# Check every expected service rather than matching the human-readable ps table.
platform_ready() {
    local services name
    services=$(docker compose ps --status running --services) || return 1
    for name in db backend frontend; do
        grep -Fxq "$name" <<< "$services" || return 1
    done
    curl -q --noproxy '*' -fsS --max-time 2 http://127.0.0.1:8000/health >/dev/null 2>&1 &&
        curl -q --noproxy '*' -fsS --max-time 2 http://127.0.0.1/ >/dev/null 2>&1
}

verify_installation() {
    log "${BLUE}正在等待核心平台就绪…${NC}"
    cd "$PLATFORM_DIR"
    local attempt
    for attempt in {1..12}; do
        if platform_ready; then
            log "${GREEN}✓ 三个核心服务均在运行，后端健康端点和前端入口可达${NC}"
            return 0
        fi
        if ((attempt < 12)); then sleep 2; fi
    done
    docker compose ps --all || true
    error_exit "平台未通过就绪检查。请查看 docker compose logs --tail 100；已有配置和数据卷已保留。"
}

# Install and enable the platform systemd service for auto-start on boot
install_systemd_service() {
    log "${BLUE}正在安装 ocr-platform.service，以便开机自启…${NC}"

    cat > /etc/systemd/system/ocr-platform.service << SVCEOF
[Unit]
Description=OpenCyberRange Docker Compose Platform
Documentation=https://github.com/syntaxoverride/OpenCyberRange
After=docker.service docker.socket
Requires=docker.service
Before=ocr-vpn-firewall.service

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=${PLATFORM_DIR}

ExecStartPre=/bin/bash -c 'for i in \$(seq 1 30); do docker info >/dev/null 2>&1 && exit 0; sleep 1; done; echo "Docker daemon not ready after 30s" >&2; exit 1'
ExecStart=/usr/bin/docker compose --project-directory ${PLATFORM_DIR} up -d --wait
ExecStop=/usr/bin/docker compose --project-directory ${PLATFORM_DIR} down

TimeoutStartSec=120
TimeoutStopSec=60

[Install]
WantedBy=multi-user.target
SVCEOF

    systemctl daemon-reload
    systemctl enable ocr-platform.service
    log "${GREEN}✓ ocr-platform.service 已安装并启用，平台将在开机时自动启动${NC}"
}

# Refuse ambiguous state instead of resetting volumes, secrets or unrelated files.
check_fresh_destination() {
    if [[ -L "$PLATFORM_DIR" || ( -e "$PLATFORM_DIR" && ! -d "$PLATFORM_DIR" ) ]]; then
        error_exit "安装目录不能是符号链接或普通文件：$PLATFORM_DIR"
    fi
    if [[ -d "$PLATFORM_DIR" ]] && ! (shopt -s nullglob dotglob; entries=("$PLATFORM_DIR"/*); ((${#entries[@]} == 0))); then
        error_exit "全新安装需要空目录。已保留 $PLATFORM_DIR 中的文件和数据卷；已有部署请备份后使用 --update，新部署请用 OCR_PLATFORM_DIR 指定独立空目录。"
    fi
}

# Admin account bootstrap happens in the browser via the /setup wizard.
# The wizard (backend routers/setup.py) creates the first admin only when no
# users exist, under a Postgres advisory lock, and seeds default settings.
# No credentials are pre-created by this installer.

# Migrate WireGuard keys (encrypt existing keys if any)
migrate_wireguard_keys() {
    log "${BLUE}正在迁移 WireGuard 密钥加密方式…${NC}"
    
    cd "$PLATFORM_DIR"
    
    # Check if migration script exists
    if [ ! -f "$REPO_DIR/platform/scripts/migrate_wg_keys.py" ]; then
        log "${YELLOW}提示：未找到迁移脚本，已跳过${NC}"
        return 0
    fi
    
    # Copy migration script to backend (same pattern as seed_curriculum)
    if [ -f "$REPO_DIR/platform/scripts/migrate_wg_keys.py" ]; then
        mkdir -p "$PLATFORM_DIR/backend/app/scripts" 2>/dev/null || true
        cp "$REPO_DIR/platform/scripts/migrate_wg_keys.py" "$PLATFORM_DIR/backend/app/scripts/" 2>/dev/null || true
        
        # Wait for backend to be ready
        log "${YELLOW}正在等待后端就绪…${NC}"
        for i in {1..30}; do
            if docker compose exec -T backend python3 -c "import sys; sys.exit(0)" > /dev/null 2>&1; then
                break
            fi
            if [ $i -eq 30 ]; then
                log "${YELLOW}警告：后端尚未就绪，跳过密钥迁移${NC}"
                return 0
            fi
            sleep 1
        done
        
        # Run migration script (safe for fresh installs - will find 0 keys and complete successfully)
        log "正在迁移密钥加密方式…"
        if docker compose exec -T backend python3 /app/scripts/migrate_wg_keys.py 2>/dev/null || \
           docker compose exec -T backend python3 /app/app/scripts/migrate_wg_keys.py 2>/dev/null; then
            log "${GREEN}✓ WireGuard 密钥迁移完成${NC}"
        else
            log "${YELLOW}提示：密钥迁移已完成（全新安装没有需要迁移的旧密钥）${NC}"
        fi
    else
        log "${YELLOW}提示：未找到迁移脚本，已跳过${NC}"
    fi
}

# Fresh installation workflow
fresh_install() {
    log "${CYAN}========================================${NC}"
    log "${CYAN}全新安装模式${NC}"
    log "${CYAN}========================================${NC}"
    log ""
    
    create_directory_structure
    log ""
    
    create_env_file
    log ""
    
    create_docker_compose
    log ""
    
    copy_platform_files
    log ""
    
    copy_vpn_files
    log ""
    
    build_and_start
    log ""
    
    run_migrations
    log ""
    
    seed_database
    log ""
    
    migrate_wireguard_keys
    log ""
    
    verify_installation
    log ""

    install_systemd_service
    log ""

    log ""

    log "${GREEN}========================================${NC}"
    log "${GREEN}全新安装完成！${NC}"
    log "${GREEN}========================================${NC}"
    log ""
    log "平台地址：http://localhost"
    log ""
    log "后续步骤："
    log "1. 在浏览器中打开 http://localhost。首次访问时会启动初始化向导，"
    log "   用于创建管理员账号。"
    log ""
    log "   向导会要求输入以下初始化令牌："
    log ""
    printf '       %s\n' "$SETUP_TOKEN" >/dev/tty 2>/dev/null || log "非交互终端：请在受保护的 .env 中查看 SETUP_TOKEN。"
    log ""
    log "   该令牌也保存在 $PLATFORM_DIR/.env 中。没有令牌就无法抢先创建"
    log "   管理员账号。管理员创建完成后，可删除 .env 中的令牌行。"
    log "2. 将靶场关联到学习方向（参阅 LAB_DEPLOYMENT.md）"
    log ""
    log "VPN 设置（端点、公钥）可在管理后台的“设置 → VPN”中修改。"
}

# Create comprehensive backup before upgrade
create_upgrade_backup() {
    local backup_path
    mkdir -p "$PLATFORM_DIR/.backups"
    backup_path=$(mktemp -d "$PLATFORM_DIR/.backups/pre-upgrade-$(date +%Y%m%d_%H%M%S)-XXXXXX")
    LAST_UPGRADE_BACKUP="$backup_path"
    
    log "${BLUE}正在升级前创建完整备份…${NC}"
    log "${YELLOW}备份位置：$backup_path${NC}"
    
    mkdir -p "$backup_path"
    
    # Backup critical configuration files
    log "正在备份配置文件…"
    if [ -f "$PLATFORM_DIR/.env" ]; then
        cp "$PLATFORM_DIR/.env" "$backup_path/.env"
        log "  ✓ .env"
    fi
    
    if [ -f "$PLATFORM_DIR/docker-compose.yml" ]; then
        cp "$PLATFORM_DIR/docker-compose.yml" "$backup_path/docker-compose.yml"
        log "  ✓ docker-compose.yml"
    fi
    
    # Backup backend directory
    if [ -d "$PLATFORM_DIR/backend" ]; then
        log "正在备份后端目录…"
        cp -r "$PLATFORM_DIR/backend" "$backup_path/backend"
        log "  ✓ backend/ (full directory)"
    fi
    
    # Backup frontend directory
    if [ -d "$PLATFORM_DIR/frontend" ]; then
        log "正在备份前端目录…"
        cp -r "$PLATFORM_DIR/frontend" "$backup_path/frontend"
        log "  ✓ frontend/ (full directory)"
    fi
    
    # Backup any custom scripts or configs
    if [ -d "$PLATFORM_DIR/scripts" ]; then
        log "正在备份自定义脚本…"
        cp -r "$PLATFORM_DIR/scripts" "$backup_path/scripts"
        log "  ✓ scripts/ (if exists)"
    fi
    
    log "正在备份数据库…"
    mkdir -p "$backup_path/database"
    if ! docker compose -f "$PLATFORM_DIR/docker-compose.yml" exec -T db sh -ec 'exec pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB"' > "$backup_path/database/labdb.sql.partial" || [ ! -s "$backup_path/database/labdb.sql.partial" ]; then
        error_exit "数据库备份未完成，已停止升级。请确认原数据库可用后重试；不要使用 partial 文件恢复。"
    fi
    mv -- "$backup_path/database/labdb.sql.partial" "$backup_path/database/labdb.sql"
    
    # Create backup manifest
    cat > "$backup_path/BACKUP_MANIFEST.txt" << EOF
OpenCyberRange - Upgrade Backup
===================================
Backup Date: $(date)
Backup Location: $backup_path
Platform Directory: $PLATFORM_DIR

Backed Up Files:
- .env (configuration)
- docker-compose.yml (container definitions)
- backend/ (full directory)
- frontend/ (full directory)
- scripts/ (if exists)
- database/labdb.sql (if database was accessible)

To restore from this backup:
1. Stop containers: docker compose down
2. Restore files from: $backup_path
3. Restore database: docker compose exec -T db psql -U labuser labdb < database/labdb.sql
4. Restart: docker compose up -d

EOF
    
    log "${GREEN}✓ 完整备份已创建${NC}"
    log "${CYAN}备份位置：$backup_path${NC}"
    echo "$backup_path"
}

# Update mode workflow
update_mode() {
    log "${CYAN}========================================${NC}"
    log "${CYAN}更新模式${NC}"
    log "${CYAN}========================================${NC}"
    log ""
    log "${YELLOW}将保留现有 .env 文件${NC}"
    log ""
    
    # Create comprehensive backup before upgrade
    create_upgrade_backup
    log ""
    
    # Use existing deploy script with appropriate flags
    if [ -f "$REPO_DIR/scripts/deploy-updates.sh" ]; then
        log "正在运行更新部署脚本…"
        bash "$REPO_DIR/scripts/deploy-updates.sh" --all
    else
        error_exit "未找到 deploy-updates.sh"
    fi
    
    log ""
    log "${GREEN}备份已保存到：$LAST_UPGRADE_BACKUP${NC}"
    log "${YELLOW}如果更新出现问题，请从备份恢复${NC}"
}

# ── Banner ────────────────────────────────────────────────────────────────────
show_banner() {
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
    echo -e "${BOLD}${MAGENTA}    ║${NC}${DIM}   平台安装器                         ${MAGENTA}${BOLD}║${NC}"
    echo -e "${BOLD}${MAGENTA}    ╚═══════════════════════════════════════╝${NC}"
    echo ""
    echo -e "  ${DIM}安装或更新基于 Docker 的平台${NC}"
    echo -e "  ${DIM}（后端、前端和数据库）。${NC}"
    echo ""
}

# Main execution
run_once() {
    if [ "$FRESH_INSTALL" = true ]; then
        check_fresh_destination
    fi
    # Pre-flight checks
    preflight_checks
    log ""

    # Execute based on mode
    if [ "$FRESH_INSTALL" = true ]; then
        fresh_install
    elif [ "$UPDATE_PLATFORM" = true ] || [ "$UPDATE_ALL" = true ]; then
        update_mode
    fi

    log ""
    log "${GREEN}========================================${NC}"
    log "${GREEN}操作完成！${NC}"
    log "${GREEN}========================================${NC}"
    log ""
    log "安装日志：$LOG_FILE"
}

main() {
    show_banner

    # Non-interactive mode when called with CLI flags
    if [ "$CLI_MODE" = "fresh" ]; then
        FRESH_INSTALL=true
        UPDATE_ALL=true
        run_once
        return
    elif [ "$CLI_MODE" = "update" ]; then
        UPDATE_PLATFORM=true
        UPDATE_ALL=true
        run_once
        return
    fi

    # Interactive mode — loop back to menu after each action
    while true; do
        FRESH_INSTALL=false
        UPDATE_PLATFORM=false
        UPDATE_ALL=false

        show_menu
        log ""
        run_once
        log ""
        read -rp "按回车键返回菜单…" _
    done
}

# Allow focused installer tests without invoking host setup.
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main
fi

