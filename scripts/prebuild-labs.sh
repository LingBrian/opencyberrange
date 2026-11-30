#!/bin/bash
# ==============================================================================
# OpenCyberRange — Pre-build Lab Docker Images
# ==============================================================================
#
# Builds all lab Docker images ahead of time so student spawns are instant.
# Without pre-building, the first spawn triggers a full Docker build which
# can take minutes and hit the 120s timeout.
#
# USAGE:
#   ./scripts/prebuild-labs.sh                    # Build all labs
#   ./scripts/prebuild-labs.sh --track Windows    # Build one track
#   ./scripts/prebuild-labs.sh --lab windows-1-1-basic-port-scan  # Build one lab
#   ./scripts/prebuild-labs.sh --dry-run          # Show what would be built
#   ./scripts/prebuild-labs.sh --parallel 4       # Build 4 labs at a time
#
# ==============================================================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m'

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
source "$SCRIPT_DIR/mirror-config.sh"
ocr_mirror_defaults
LABS_DIR="${OCR_LABS_DIR:-$PROJECT_ROOT/platform/labs}"
LOG_DIR="$PROJECT_ROOT/scripts/.build-logs"

# Defaults
FILTER_TRACK=""
FILTER_LAB=""
DRY_RUN=false
PARALLEL=1
FORCE=false

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --track)
            FILTER_TRACK="$2"
            shift 2
            ;;
        --lab)
            FILTER_LAB="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --parallel)
            PARALLEL="$2"
            shift 2
            ;;
        --force)
            FORCE=true
            shift
            ;;
        --help|-h)
            echo "用法：$0 [选项]"
            echo ""
            echo "预先构建靶场 Docker 镜像，缩短学员首次启动等待时间。"
            echo ""
            echo "选项："
            echo "  --track TRACK    只构建指定方向目录中的靶场（如 Windows、Web）"
            echo "  --lab SLUG       只构建指定标识符的靶场"
            echo "  --parallel N     同时构建 N 个靶场（默认 1）"
            echo "  --force          即使镜像已存在也强制重新构建（--no-cache）"
            echo "  --dry-run        只显示将要构建的靶场"
            echo "  -h, --help       显示此帮助信息"
            exit 0
            ;;
        *)
            echo -e "${RED}未知选项：$1${NC}"
            exit 1
            ;;
    esac
done

# Verify Docker is available
if ! command -v docker &> /dev/null; then
    echo -e "${RED}错误：未安装 Docker，或 PATH 中找不到 Docker${NC}"
    exit 1
fi

if ! docker compose version &> /dev/null; then
    echo -e "${RED}错误：Docker Compose 不可用${NC}"
    exit 1
fi

# --- Disk headroom -----------------------------------------------------------
# A full prebuild writes tens of GB of images + build cache. When the docker
# filesystem fills mid-run, image-layer and apt writes truncate, and apt then
# fails with the deeply misleading "At least one invalid signature was
# encountered" -- which looks like a network/GPG bug, not "no space left". So
# guard on free space up front AND before every build, and report it plainly.
DOCKER_ROOT="$(docker info -f '{{.DockerRootDir}}' 2>/dev/null || echo /var/lib/docker)"
CRITICAL_FREE_GB="${OCR_PREBUILD_MIN_FREE_GB:-10}"     # abort below this
RECOMMEND_FREE_GB="${OCR_PREBUILD_RECOMMEND_GB:-60}"   # warn below this
avail_gb() { df -BG --output=avail "$DOCKER_ROOT" 2>/dev/null | tail -1 | tr -dc '0-9'; }

# Create log directory
mkdir -p "$LOG_DIR"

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
echo -e "${BOLD}${MAGENTA}    ║${NC}${DIM}   预构建靶场镜像                       ${MAGENTA}${BOLD}║${NC}"
echo -e "${BOLD}${MAGENTA}    ╚═══════════════════════════════════════╝${NC}"
echo ""

if [ "$DRY_RUN" = true ]; then
    echo -e "${YELLOW}预览模式：不会构建镜像${NC}"
    echo ""
fi

# Collect labs to build
declare -a LABS_TO_BUILD=()

for track_dir in "$LABS_DIR"/*/; do
    track_name=$(basename "$track_dir")

    # Skip hidden directories
    [[ "$track_name" == .* ]] && continue

    # Filter by track if specified
    if [ -n "$FILTER_TRACK" ] && [ "$track_name" != "$FILTER_TRACK" ]; then
        continue
    fi

    for lab_dir in "$track_dir"*/; do
        lab_slug=$(basename "$lab_dir")

        # Skip hidden directories
        [[ "$lab_slug" == .* ]] && continue

        # Filter by specific lab if specified
        if [ -n "$FILTER_LAB" ] && [ "$lab_slug" != "$FILTER_LAB" ]; then
            continue
        fi

        # Must have docker-compose.yml
        if [ ! -f "$lab_dir/docker-compose.yml" ]; then
            continue
        fi

        LABS_TO_BUILD+=("$track_name|$lab_slug|$lab_dir")
    done
done

TOTAL=${#LABS_TO_BUILD[@]}

if [ "$TOTAL" -eq 0 ]; then
    echo -e "${YELLOW}没有找到需要构建的靶场。${NC}"
    if [ -n "$FILTER_TRACK" ]; then
        echo "  方向筛选：$FILTER_TRACK"
    fi
    if [ -n "$FILTER_LAB" ]; then
        echo "  靶场筛选：$FILTER_LAB"
    fi
    exit 0
fi

echo -e "找到 ${GREEN}$TOTAL${NC} 个待构建靶场"
echo ""

# --- Order by curriculum so a backgrounded prebuild readies the labs students
#     hit first, first: Level 1 of every track, then Level 2, ... capstones last.
_lab_level() {
    case "$1" in
        *final*|*capstone*) echo 900 ;;
        *midterm*|*exam*)   echo 800 ;;
        *) local l; l=$(printf '%s' "$1" | grep -oE '\-[0-9]+\-' | head -1 | tr -d '-'); echo "${l:-500}" ;;
    esac
}
if [ "$DRY_RUN" != true ] && [ -z "$FILTER_LAB" ] && [ "$TOTAL" -gt 1 ]; then
    _keyed=()
    for _e in "${LABS_TO_BUILD[@]}"; do
        IFS='|' read -r _t _s _d <<< "$_e"
        _keyed+=("$(printf '%03d' "$(_lab_level "$_s")")|$_e")
    done
    IFS=$'\n' _sorted=($(printf '%s\n' "${_keyed[@]}" | sort)); unset IFS
    LABS_TO_BUILD=()
    for _e in "${_sorted[@]}"; do LABS_TO_BUILD+=("${_e#*|}"); done
fi

# --- Progress file the backend reads (/labs/.prebuild-progress.json) to show a
#     "still preparing" banner and gate spawns of not-yet-built labs. ---
PROGRESS_FILE="$LABS_DIR/.prebuild-progress.json"
_done_slugs=(); _failed_slugs=()
_json_array() { if [ "$#" -eq 0 ]; then echo "[]"; else local o; o=$(printf '"%s",' "$@"); echo "[${o%,}]"; fi; }
write_progress() {
    [ "$DRY_RUN" = true ] && return 0
    printf '{"total":%d,"done_count":%d,"done":%s,"failed":%s,"building":"%s","complete":%s}\n' \
        "$TOTAL" "${#_done_slugs[@]}" "$(_json_array "${_done_slugs[@]}")" \
        "$(_json_array "${_failed_slugs[@]}")" "${1:-}" "${2:-false}" \
        > "$PROGRESS_FILE" 2>/dev/null || true
}
write_progress "" false

# --- Disk preflight: fail fast with a plain message, not 60 cryptic GPG errors
if [ "$DRY_RUN" != true ]; then
    FREE_NOW=$(avail_gb)
    if [ -n "$FREE_NOW" ]; then
        echo -e "磁盘：${DOCKER_ROOT} 剩余 ${FREE_NOW}G"
        if [ "$FREE_NOW" -lt "$CRITICAL_FREE_GB" ]; then
            echo -e "${RED}${BOLD}磁盘空间不足，无法构建。${NC}${DOCKER_ROOT} 仅剩 ${FREE_NOW}G，最低要求为 ${CRITICAL_FREE_GB}G。"
            echo -e "${RED}完整预构建需要数十 GB；磁盘写满可能损坏构建结果，并让 apt 误报"
            echo -e "\"invalid signature\"（签名无效）。${NC}"
            echo -e "${YELLOW}请释放空间（docker builder prune -af）或扩容磁盘后重试。${NC}"
            exit 1
        fi
        if [ "$FREE_NOW" -lt "$RECOMMEND_FREE_GB" ]; then
            echo -e "${YELLOW}警告：当前剩余 ${FREE_NOW}G，低于完整预构建建议的 ${RECOMMEND_FREE_GB}G。"
            echo -e "构建过程中可能耗尽空间，请留意后续磁盘空间提示。${NC}"
        fi
        echo ""
    fi
fi

# Build function for a single lab
build_lab() {
    local track_name="$1"
    local lab_slug="$2"
    local lab_dir="$3"
    local index="$4"
    local total="$5"
    local log_file="$LOG_DIR/${lab_slug}.log"

    if [ "$DRY_RUN" = true ]; then
        echo -e "  [${index}/${total}] ${BLUE}将构建：${NC} ${track_name}/${lab_slug}"
        return 0
    fi

    echo -e "  [${index}/${total}] ${BLUE}正在构建：${NC} ${track_name}/${lab_slug}…"

    local build_args=("docker" "compose" "-f" "$lab_dir/docker-compose.yml" "-p" "prebuild-${lab_slug}" "build")
    # Compose build args are not inherited from the host environment automatically.
    local apt_url="$APT_UBUNTU_MIRROR_URL"
    if grep -Rql '^FROM kalilinux/' "$lab_dir" --include=Dockerfile; then
        apt_url="$APT_KALI_MIRROR_URL"
    fi
    build_args+=("--build-arg" "APT_MIRROR_URL=$apt_url" "--build-arg" "PIP_INDEX_URL=$PIP_INDEX_URL")

    if [ "$FORCE" = true ]; then
        build_args+=("--no-cache")
    fi

    if "${build_args[@]}" > "$log_file" 2>&1; then
        echo -e "  [${index}/${total}] ${GREEN}成功${NC}  ${track_name}/${lab_slug}"
        return 0
    else
        echo -e "  [${index}/${total}] ${RED}失败${NC} ${track_name}/${lab_slug}"
        echo -e "           ${YELLOW}日志：$log_file${NC}"
        return 1
    fi
}

# Build labs
SUCCESS=0
FAILED=0
FAILED_LABS=()

DISK_ABORT=false
for i in "${!LABS_TO_BUILD[@]}"; do
    IFS='|' read -r track_name lab_slug lab_dir <<< "${LABS_TO_BUILD[$i]}"
    index=$((i + 1))

    # Stop BEFORE the disk fills. A truncated image/apt write does not just fail
    # the current lab -- it corrupts silently and surfaces as apt "invalid
    # signature" on every following build. A clean stop with a real reason beats
    # dozens of red herrings.
    if [ "$DRY_RUN" != true ]; then
        FREE_NOW=$(avail_gb)
        if [ -n "$FREE_NOW" ] && [ "$FREE_NOW" -lt "$CRITICAL_FREE_GB" ]; then
            echo ""
            echo -e "${RED}${BOLD}磁盘空间不足：${DOCKER_ROOT} 剩余 ${FREE_NOW}G，低于 ${CRITICAL_FREE_GB}G 下限。${NC}"
            echo -e "${YELLOW}已构建 ${SUCCESS}/${TOTAL} 个靶场，现已停止，以免损坏镜像并导致 apt 误报"
            echo -e "\"invalid signature\"。请释放空间（docker builder prune -af）或扩容后重试。${NC}"
            DISK_ABORT=true
            break
        fi
    fi

    write_progress "$lab_slug" false
    if build_lab "$track_name" "$lab_slug" "$lab_dir" "$index" "$TOTAL"; then
        SUCCESS=$((SUCCESS + 1))
        _done_slugs+=("$lab_slug"); write_progress "" false
    else
        FAILED=$((FAILED + 1))
        FAILED_LABS+=("$track_name/$lab_slug")
        _failed_slugs+=("$lab_slug"); write_progress "" false
    fi
done
# Mark the run complete (whether all built or a disk-abort stopped it) so the
# backend stops gating spawns / showing the banner for what did build.
write_progress "" true

# Summary
echo ""
echo -e "${BLUE}==========================================${NC}"
echo -e "${BLUE}  构建结果${NC}"
echo -e "${BLUE}==========================================${NC}"
echo ""

if [ "$DRY_RUN" = true ]; then
    echo -e "  将构建：${TOTAL} 个靶场"
else
    echo -e "  总数：${TOTAL}"
    echo -e "  ${GREEN}成功：${SUCCESS}${NC}"
    if [ "$FAILED" -gt 0 ]; then
        echo -e "  ${RED}失败：${FAILED}${NC}"
        echo ""
        echo -e "  ${RED}失败的靶场：${NC}"
        for lab in "${FAILED_LABS[@]}"; do
            echo -e "    - $lab"
        done
        echo ""
        echo -e "  构建日志：$LOG_DIR/"
    fi
fi

echo ""

# Reclaim the BuildKit cache: once the images exist the cache is pure overhead
# and is the main reason the prebuild footprint balloons far past the image
# sizes. Pruning it here keeps the persistent footprint to just the images.
if [ "$DRY_RUN" != true ]; then
    echo -e "正在清理构建缓存（仅保留镜像占用的空间）…"
    docker builder prune -f >/dev/null 2>&1 || true
    LEFT=$(avail_gb); [ -n "$LEFT" ] && echo -e "  清理后 ${DOCKER_ROOT} 剩余 ${LEFT}G。"
    echo ""
fi

# Exit non-zero if any build failed OR we stopped on disk, so the installer warns.
if [ "$FAILED" -gt 0 ] || [ "$DISK_ABORT" = true ]; then
    exit 1
fi
