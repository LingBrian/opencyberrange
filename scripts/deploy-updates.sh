#!/bin/bash
# ==============================================================================
# OpenCyberRange — Update Deployment
# ==============================================================================
#
# Pulls latest changes and applies platform updates (backend, frontend, DB).
# Typically called from setup-range-server.sh Update menu option.
#
# USAGE:
#   sudo bash deploy-updates.sh              # Deploy everything
#   sudo bash deploy-updates.sh --platform   # Deploy platform only
#   sudo bash deploy-updates.sh --dry-run    # Preview without changes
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
# Detect actual user's home directory even when running with sudo
if [ -n "$SUDO_USER" ]; then
    ACTUAL_HOME=$(getent passwd "$SUDO_USER" | cut -d: -f6)
else
    ACTUAL_HOME="$HOME"
fi
PLATFORM_DIR="${OCR_PLATFORM_DIR:-$ACTUAL_HOME/opencyberrange}"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REPO_DIR/scripts/platform-readiness.sh"
source "$REPO_DIR/scripts/platform-seed.sh"
BACKUP_DIR="$PLATFORM_DIR/.backups"
LOG_FILE="$REPO_DIR/scripts/deploy.log"
STATE_FILE="$REPO_DIR/scripts/.update-state"

# Default options
DEPLOY_PLATFORM=false
DRY_RUN=false
PREBUILD_IMAGES=false

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --platform|--vpn|--all)
            DEPLOY_PLATFORM=true
            shift
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --prebuild)
            PREBUILD_IMAGES=true
            shift
            ;;
        *)
            echo -e "${RED}未知选项：$1${NC}"
            echo "用法：$0 [--platform] [--all] [--dry-run] [--prebuild]"
            exit 1
            ;;
    esac
done

# If no options specified, default to deploying everything
if [ "$DEPLOY_PLATFORM" = false ]; then
    DEPLOY_PLATFORM=true
fi

# Logging function
log() {
    if [[ $DRY_RUN == true ]]; then
        printf '%b\n' "$1"
    else
        printf '%b\n' "$1" | tee -a "$LOG_FILE"
    fi
}

# Error handling
error_exit() {
    log "${RED}错误：$1${NC}"
    exit 1
}

# Pre-flight checks
preflight_checks() {
    log "${BLUE}正在执行更新前检查…${NC}"
    
    # Check if running on server
    if [ ! -d "$PLATFORM_DIR" ]; then
        error_exit "未找到平台目录：$PLATFORM_DIR\n此脚本必须在靶场平台服务器上运行。"
    fi
    
    # Check if git repo (optional - ZIP downloads work too)
    if [ ! -d "$REPO_DIR/.git" ]; then
        log "${YELLOW}⚠ 当前目录不是 Git 仓库，按 ZIP 下载版处理${NC}"
        log "${YELLOW}  运行更新前请确认已解压最新 ZIP 包${NC}"
    fi
    
    # Check if docker is available
    if ! command -v docker &> /dev/null; then
        error_exit "未安装 Docker，或 PATH 中找不到 Docker"
    fi
    
    # Check if docker compose is available
    if ! docker compose version &> /dev/null; then
        error_exit "Docker Compose 不可用"
    fi
    
    # Check if we're in the platform directory for docker compose
    if [ ! -f "$PLATFORM_DIR/docker-compose.yml" ]; then
        error_exit "在 $PLATFORM_DIR 中未找到 docker-compose.yml"
    fi
    
    log "${GREEN}✓ 更新前检查通过${NC}"
}

# Create backup
create_backup() {
    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}[预览] 将在 $BACKUP_DIR 下创建独立备份${NC}"
        return 0
    fi
    mkdir -p -- "$BACKUP_DIR"
    LAST_DEPLOY_BACKUP=$(mktemp -d "$BACKUP_DIR/deploy-$(date +%Y%m%d_%H%M%S)-XXXXXX")
    local backup_path=$LAST_DEPLOY_BACKUP
    log "${BLUE}正在 $backup_path 创建备份…${NC}"
    
    # Backup critical files
    if [ -f "$PLATFORM_DIR/.env" ]; then
        cp "$PLATFORM_DIR/.env" "$backup_path/.env"
    fi
    
    if [ -d "$PLATFORM_DIR/backend" ]; then
        cp -r "$PLATFORM_DIR/backend" "$backup_path/backend"
    fi
    
    if [ -d "$PLATFORM_DIR/frontend" ]; then
        cp -r "$PLATFORM_DIR/frontend" "$backup_path/frontend"
    fi
    
    log "${GREEN}✓ 备份已创建${NC}"
}

# Pull latest from git (or skip if ZIP download)
git_pull() {
    # Skip git pull if not a git repository (ZIP download)
    if [ ! -d "$REPO_DIR/.git" ]; then
        log "${YELLOW}⚠ 当前不是 Git 仓库，跳过 git pull${NC}"
        log "${YELLOW}  请确认已经解压最新 ZIP 包${NC}"
        return 0
    fi
    
    log "${BLUE}正在从 Git 拉取最新改动…${NC}"
    
    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}[预览] 将运行：git pull${NC}"
        return 0
    fi
    
    cd "$REPO_DIR"
    # Pull as the repo owner, not root. A root `git pull` writes root-owned
    # objects into the user's .git (and modern git refuses the pull outright as
    # "dubious ownership"), which then breaks the user's own later `git pull`.
    local git_ok=0
    if [ "$EUID" -eq 0 ] && [ -n "$SUDO_USER" ]; then
        sudo -u "$SUDO_USER" git pull && git_ok=1
    else
        git pull && git_ok=1
    fi
    # Restore ownership either way, in case a partial fetch touched .git as root.
    if [ "$EUID" -eq 0 ] && [ -n "$SUDO_USER" ]; then
        chown -R "$SUDO_USER:$SUDO_USER" "$REPO_DIR/.git" 2>/dev/null || true
    fi
    if [ "$git_ok" -ne 1 ]; then
        # A private or unreachable remote must not abort the whole update. The
        # local tree is a valid source: rebuild and restart from what is here.
        log "${YELLOW}⚠ git pull 失败（远端可能不可达或为私有仓库），继续使用本地文件。${NC}"
        return 0
    fi
    
    log "${GREEN}✓ Git pull successful${NC}"
}

# Apply platform update
apply_platform_update() {
    log "${BLUE}正在应用平台更新…${NC}"
    
    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}[预览] 将复制平台文件到 $PLATFORM_DIR${NC}"
        return 0
    fi
    
    # Copy backend files
    # NOTE: rsync runs as root to handle root-owned __pycache__ files
    # created by Docker containers, then chown restores real user ownership.
    if [ -d "$REPO_DIR/platform/backend" ]; then
        log "正在复制后端文件…"
        if command -v rsync &> /dev/null; then
            rsync -rlpt --delete --exclude='__pycache__' "$REPO_DIR/platform/backend/" "$PLATFORM_DIR/backend/"
        else
            find "$REPO_DIR/platform/backend" -mindepth 1 -maxdepth 1 -exec cp -r {} "$PLATFORM_DIR/backend/" \;
        fi
        if [ "$EUID" -eq 0 ] && [ -n "$SUDO_USER" ]; then
            chown -R "$SUDO_USER:$SUDO_USER" "$PLATFORM_DIR/backend/"
        fi
    else
        error_exit "未找到平台后端目录"
    fi

    # Copy frontend files
    if [ -d "$REPO_DIR/platform/frontend" ]; then
        log "正在复制前端文件…"
        if command -v rsync &> /dev/null; then
            # Never sync wiki/ from the repo. The deployed build context holds
            # the real wiki tree, built by platform/scripts/deploy-wiki.sh from
            # wikis.yaml and courses.json. The copy in the repo is a stale
            # fragment with no course/ or range/ subdirectory, so --delete would
            # take out every course and range wiki and the next image build
            # would bake the loss in. Course workbooks vanished this way once
            # already and it surfaced as a student unable to open a workbook.
            rsync -rlpt --delete --exclude='__pycache__' --exclude='wiki' \
                "$REPO_DIR/platform/frontend/" "$PLATFORM_DIR/frontend/"
        else
            # Same exclusion as the rsync path above: the repo's wiki/ is a
            # stale fragment and must not land on top of the built tree.
            find "$REPO_DIR/platform/frontend" -mindepth 1 -maxdepth 1 \
                -name wiki -prune -o -exec cp -r {} "$PLATFORM_DIR/frontend/" \;
        fi
        if [ "$EUID" -eq 0 ] && [ -n "$SUDO_USER" ]; then
            chown -R "$SUDO_USER:$SUDO_USER" "$PLATFORM_DIR/frontend/"
        fi
    else
        error_exit "未找到平台前端目录"
    fi

    # Copy db files (ensure-db-password entrypoint wrapper)
    if [ -d "$REPO_DIR/platform/db" ]; then
        log "正在复制数据库文件…"
        mkdir -p "$PLATFORM_DIR/db"
        if command -v rsync &> /dev/null; then
            rsync -rlpt "$REPO_DIR/platform/db/" "$PLATFORM_DIR/db/"
        else
            cp -r "$REPO_DIR/platform/db/"* "$PLATFORM_DIR/db/" 2>/dev/null || true
        fi
        chmod +x "$PLATFORM_DIR/db/"*.sh 2>/dev/null || true
        if [ "$EUID" -eq 0 ] && [ -n "$SUDO_USER" ]; then
            chown -R "$SUDO_USER:$SUDO_USER" "$PLATFORM_DIR/db/"
        fi
    fi
    
    # Initialize database schema (idempotent - safe to run multiple times)
    if [ -f "$REPO_DIR/platform/scripts/init_database.sh" ]; then
        log "正在初始化数据库结构…"
        cd "$PLATFORM_DIR"
        chmod +x "$REPO_DIR/platform/scripts/init_database.sh"
        bash "$REPO_DIR/platform/scripts/init_database.sh" || error_exit "Database initialization failed"
    fi
    
    # Fix ownership if scripts were previously created by root/Docker
    if [ -d "$PLATFORM_DIR/backend/app/scripts" ] && [ -n "$SUDO_USER" ]; then
        chown -R "$SUDO_USER:$SUDO_USER" "$PLATFORM_DIR/backend/app/scripts" 2>/dev/null || true
    fi
    
    log "${GREEN}✓ 平台更新已应用${NC}"
}


# Patch docker-compose.yml to add the db password sync entrypoint
# This is a one-time migration for installations created before this fix.
patch_docker_compose() {
    local compose_file="${PATCH_COMPOSE_FILE:-$PLATFORM_DIR/docker-compose.yml}"

    if [ ! -f "$compose_file" ]; then
        return 0
    fi

    # Skip if already patched
    if grep -q "ensure-db-password.sh" "$compose_file" 2>/dev/null; then
        log "${GREEN}✓ docker-compose.yml 已包含密码同步入口${NC}"
        return 0
    fi

    log "正在向 docker-compose.yml 添加数据库密码同步入口…"

    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}[预览] 将修改 docker-compose.yml${NC}"
        return 0
    fi

    # Add entrypoint line after "container_name: ocr-db"
    sed -i '/container_name: ocr-db/a\    entrypoint: ["/usr/local/bin/ensure-db-password.sh"]' "$compose_file"

    # Add volume mount for the entrypoint script after the postgres_data volume line
    sed -i '/postgres_data:\/var\/lib\/postgresql\/data/a\      - ./db/ensure-db-password.sh:/usr/local/bin/ensure-db-password.sh:ro' "$compose_file"

    log "${GREEN}✓ 已向 docker-compose.yml 添加密码同步入口${NC}"
}

# Patch docker-compose.yml to add workbook/wiki shared volumes.
# Enables the backend to build the wiki (mkdocs) and share output with nginx.
patch_workbook_volumes() {
    local compose_file="${PATCH_COMPOSE_FILE:-$PLATFORM_DIR/docker-compose.yml}"

    if [ ! -f "$compose_file" ]; then
        return 0
    fi

    # Skip if already patched
    if grep -q "workbook_data" "$compose_file" 2>/dev/null; then
        log "${GREEN}✓ docker-compose.yml 已包含学习手册数据卷${NC}"
        return 0
    fi

    log "正在向 docker-compose.yml 添加学习手册和 Wiki 数据卷…"

    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}[预览] 将向 docker-compose.yml 添加学习手册数据卷${NC}"
        return 0
    fi

    # Add workbook + wiki volumes to backend service (after the /labs:ro line)
    sed -i '/\${LABS_HOST_PATH}:\/labs:ro/a\      - workbook_data:/workbook\n      - wiki_html:/wiki_output' "$compose_file"

    # Add wiki volume to frontend service (before depends_on: backend)
    sed -i '/container_name: ocr-frontend/a\    volumes:\n      - wiki_html:/usr/share/nginx/wiki' "$compose_file"

    # Add named volumes at the end (after postgres_data:)
    sed -i '/^  postgres_data:[[:space:]]*$/a\  workbook_data:\n  wiki_html:' "$compose_file"

    log "${GREEN}✓ 已向 docker-compose.yml 添加学习手册和 Wiki 数据卷${NC}"
}

# Patch docker-compose.yml to add the wiki_courses shared volume.
# Enables per-course wiki builds (admin, winpt, linpt, etc.) shared between
# the backend builder and the nginx frontend.
patch_wiki_courses_volume() {
    local compose_file="${PATCH_COMPOSE_FILE:-$PLATFORM_DIR/docker-compose.yml}"

    if [ ! -f "$compose_file" ]; then
        return 0
    fi

    # Skip if already patched
    if grep -q "wiki_courses" "$compose_file" 2>/dev/null; then
        log "${GREEN}✓ docker-compose.yml 已包含 wiki_courses 数据卷${NC}"
        return 0
    fi

    log "正在向 docker-compose.yml 添加 wiki_courses 数据卷…"

    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}[预览] 将向 docker-compose.yml 添加 wiki_courses 数据卷${NC}"
        return 0
    fi

    # Add wiki_courses volume to backend service (after wiki_html line)
    sed -i '/wiki_html:\/wiki_output/a\      - wiki_courses:/wiki_courses' "$compose_file"

    # Add wiki_courses volume to frontend service (after wiki_html line)
    sed -i '/wiki_html:\/usr\/share\/nginx\/wiki$/a\      - wiki_courses:/usr/share/nginx/wiki-courses' "$compose_file"

    # Add named volume at the end (after wiki_html:)
    sed -i '/^  wiki_html:$/a\  wiki_courses:' "$compose_file"

    log "${GREEN}✓ 已向 docker-compose.yml 添加 wiki_courses 数据卷${NC}"
}

# Validate all legacy edits together before replacing the live Compose file.
patch_runtime_compose() (
    local original="$PLATFORM_DIR/docker-compose.yml" PATCH_COMPOSE_FILE
    if [[ $DRY_RUN == true ]]; then
        PATCH_COMPOSE_FILE=$original
    else
        [[ -f $original && ! -L $original ]] || error_exit '部署 Compose 必须是普通文件；自定义符号链接请手动迁移。'
        PATCH_COMPOSE_FILE=$(mktemp "$PLATFORM_DIR/.compose-patch-XXXXXX.yml")
        trap 'rm -f -- "$PATCH_COMPOSE_FILE"' EXIT
        cp -p -- "$original" "$PATCH_COMPOSE_FILE"
    fi
    patch_docker_compose
    patch_workbook_volumes
    patch_wiki_courses_volume
    [[ $DRY_RUN != true ]] || return 0
    (cd "$PLATFORM_DIR" && docker compose -f "$PATCH_COMPOSE_FILE" config --quiet) || error_exit 'Compose 迁移未通过验证，已保留原配置。'
    if ! cmp -s -- "$original" "$PATCH_COMPOSE_FILE"; then
        mv -- "$PATCH_COMPOSE_FILE" "$original"
    fi
)

# Seed the workbook volume with source files and build all wikis.
# Copies Workbook/, mkdocs.yml, and all mkdocs-*.yml configs into the
# workbook_data volume, then triggers a full multi-wiki build.
seed_workbook() {
    log "${BLUE}正在导入学习手册并构建全部 Wiki…${NC}"

    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}[预览] 将导入学习手册并构建全部 Wiki${NC}"
        return 0
    fi

    cd "$PLATFORM_DIR"

    # Copy workbook source into the container's /workbook volume
    if [ -d "$REPO_DIR/Workbook" ] && [ -f "$REPO_DIR/mkdocs.yml" ]; then
        log "正在复制学习手册源文件…"
        # Copy all mkdocs configs (main + course-specific)
        docker compose cp "$REPO_DIR/mkdocs.yml" backend:/workbook/mkdocs.yml 2>/dev/null || true
        for cfg in "$REPO_DIR"/mkdocs-*.yml; do
            [ -f "$cfg" ] || continue
            docker compose cp "$cfg" "backend:/workbook/$(basename "$cfg")" 2>/dev/null || true
        done
        # Use tar to copy directory contents into the volume
        tar -cf - -C "$REPO_DIR" Workbook | docker compose exec -T backend tar -xf - -C /workbook/ 2>/dev/null || true
        log "${GREEN}✓ 学习手册源文件已复制${NC}"
    else
        log "${YELLOW}⚠ 仓库中没有 Workbook/ 或 mkdocs.yml，跳过导入${NC}"
        return 0
    fi

    # Build all wikis (default + admin + static configs + dynamic course wikis)
    log "正在构建全部 Wiki（mkdocs build）…"
    if docker compose exec -T backend python -c "
from app.services.workbook_builder import build_all_wikis

# Gather dynamic course data from the database
courses = []
try:
    from app.database import SessionLocal
    from app.models import Course, CourseLabAssignment
    db = SessionLocal()
    try:
        for course in db.query(Course).filter(Course.wiki_slug.isnot(None)).all():
            assignments = db.query(CourseLabAssignment).filter(
                CourseLabAssignment.course_id == course.id,
            ).order_by(CourseLabAssignment.sort_order).all()
            paths = [a.lab.workbook for a in assignments if a.lab and a.lab.workbook]
            courses.append({
                'slug': course.wiki_slug,
                'name': course.name,
                'theme_color': course.wiki_theme_color or 'blue',
                'workbook_paths': paths,
            })
    finally:
        db.close()
except Exception as e:
    print(f'Warning: could not load courses from DB ({e}), building static configs only')

result = build_all_wikis(courses=courses if courses else None)
print(f\"Built {result['succeeded']} wikis OK, {result['failed']} failed in {result['total_duration_seconds']}s\")
for r in result['results']:
    status = 'OK' if r['success'] else 'FAIL'
    print(f\"  [{status}] {r['slug']} ({r['duration_seconds']}s)\")
    if not r['success']:
        print(f\"         {r['output'][:200]}\")
" 2>&1; then
        log "${GREEN}✓ 全部 Wiki 构建完成${NC}"
    else
        log "${YELLOW}⚠ Wiki 构建出现问题，部分页面可能仍可访问${NC}"
    fi
}

# Install/update the platform systemd service for auto-start on boot
install_systemd_service() {
    log "${BLUE}Installing/updating ocr-platform.service...${NC}"

    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}[预览] 将安装 ocr-platform.service${NC}"
        return 0
    fi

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
    systemctl enable ocr-platform.service 2>/dev/null || true
    log "${GREEN}✓ ocr-platform.service 已安装并启用${NC}"
}

# Rebuild and restart containers
rebuild_containers() {
    log "${BLUE}正在重新构建并启动容器…${NC}"
    
    local -a build_args=(build)
    case ${OCR_REBUILD_NO_CACHE:-false} in
        true) build_args+=(--no-cache) ;;
        false) ;;
        *) error_exit 'OCR_REBUILD_NO_CACHE 只接受 true 或 false' ;;
    esac
    build_args+=(backend frontend)
    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}[预览] 将运行：docker compose ${build_args[*]}${NC}"
        log "${YELLOW}[预览] 将运行：docker compose up -d${NC}"
        return 0
    fi
    
    cd "$PLATFORM_DIR"
    
    log "正在构建容器，可能需要一些时间…"
    if ! docker compose "${build_args[@]}"; then
        error_exit "Docker 构建失败"
    fi
    
    log "正在重启服务…"
    if ! docker compose up -d; then
        error_exit "Docker Compose 启动失败"
    fi
    
    log "${GREEN}✓ 容器已重新构建并启动${NC}"

    # Re-apply VPN firewall rules (Docker restart can clobber iptables)
    if systemctl is-enabled ocr-vpn-firewall.service &>/dev/null; then
        systemctl restart ocr-vpn-firewall.service 2>/dev/null && \
            log "${GREEN}✓ VPN firewall rules re-applied${NC}" || \
            log "${YELLOW}⚠ 无法重启 VPN 防火墙服务${NC}"
    fi
}

# Run database scripts (after containers are up)
run_database_scripts() {
    log "${BLUE}正在运行数据库脚本…${NC}"
    
    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}[预览] 将运行数据库脚本${NC}"
        return 0
    fi
    
    cd "$PLATFORM_DIR"
    
    seed_database

    # Run lab discovery script to update labs and flags from lab.yaml files
    log "正在扫描靶场并更新 Flag…"
    
    # Verify scripts exist on host (deployed by rsync in apply_platform_update)
    if [ ! -f "$PLATFORM_DIR/backend/app/scripts/discover_labs.py" ]; then
        log "${YELLOW}Warning: discover_labs.py not found at $PLATFORM_DIR/backend/app/scripts/discover_labs.py${NC}"
        return 0
    fi
    
    # Try multiple possible script locations
    local script_found=false
    local script_output=""
    
    # Check what's actually in the container for debugging
    log "正在检查容器目录结构…"
    docker compose exec -T backend ls -la /app/app/ 2>&1 | head -10 || true
    docker compose exec -T backend test -d /app/app/scripts && docker compose exec -T backend ls -la /app/app/scripts/ 2>&1 || true
    
    # Check if script exists in container (backend is mounted at /app, so backend/app/scripts -> /app/app/scripts)
    if docker compose exec -T backend test -f /app/app/scripts/discover_labs.py 2>/dev/null; then
        log "已找到脚本：/app/app/scripts/discover_labs.py"
        script_output=$(docker compose exec -T backend python /app/app/scripts/discover_labs.py 2>&1)
        script_found=true
    elif docker compose exec -T backend test -f /app/scripts/discover_labs.py 2>/dev/null; then
        log "已找到脚本：/app/scripts/discover_labs.py"
        script_output=$(docker compose exec -T backend python /app/scripts/discover_labs.py 2>&1)
        script_found=true
    else
        # Try copying directly into running container as fallback
        log "容器中未找到脚本，正在直接复制…"
        docker compose cp "$PLATFORM_DIR/backend/app/scripts/discover_labs.py" backend:/tmp/discover_labs.py 2>/dev/null
        if docker compose exec -T backend test -f /tmp/discover_labs.py 2>/dev/null; then
            script_output=$(docker compose exec -T backend python /tmp/discover_labs.py 2>&1)
            script_found=true
        fi
    fi
    
    if [ "$script_found" = true ]; then
        # Show output if there is any
        if [ -n "$script_output" ]; then
            echo "$script_output"
        fi
        log "${GREEN}✓ Lab discovery completed${NC}"
    else
        log "${YELLOW}警告：容器中未找到 discover_labs.py${NC}"
        log "${YELLOW}  宿主机位置：$PLATFORM_DIR/backend/app/scripts/discover_labs.py${NC}"
        log "${YELLOW}  手动运行：docker compose exec backend python /tmp/discover_labs.py${NC}"
        log "${YELLOW}  (after copying: docker compose cp $PLATFORM_DIR/backend/app/scripts/discover_labs.py backend:/tmp/)${NC}"
    fi

}

# Pre-build lab Docker images so student spawns are instant
prebuild_lab_images() {
    log "${BLUE}正在预构建靶场 Docker 镜像…${NC}"

    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}[预览] 将运行：prebuild-labs.sh${NC}"
        return 0
    fi

    local prebuild_script="$REPO_DIR/scripts/prebuild-labs.sh"
    if [ -f "$prebuild_script" ]; then
        chmod +x "$prebuild_script"
        # Run prebuild - don't fail deployment if some labs fail to build
        if bash "$prebuild_script"; then
            log "${GREEN}✓ 全部靶场镜像预构建成功${NC}"
        else
            log "${YELLOW}⚠ 部分靶场镜像构建失败，请查看上方日志${NC}"
            log "${YELLOW}  学员首次启动这些靶场时可能需要等待更久${NC}"
        fi
    else
        log "${YELLOW}⚠ 未找到 prebuild-labs.sh，跳过镜像预构建${NC}"
    fi
}

# Verify deployment
verify_deployment() {
    log "${BLUE}正在验证部署…${NC}"
    
    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}[预览] 将验证部署${NC}"
        return 0
    fi
    
    verify_core_platform
}

# Update state file
update_state() {
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    
    if [ "$DRY_RUN" = true ]; then
        return 0
    fi
    
    # Create directory if it doesn't exist and ensure proper permissions
    local state_dir=$(dirname "$STATE_FILE")
    if [ ! -d "$state_dir" ]; then
        mkdir -p "$state_dir" 2>/dev/null || {
            log "${YELLOW}警告：无法创建状态文件目录${NC}"
            return 0
        }
    fi
    
    # Try to write state file, but don't fail if we can't
    if python3 - "$STATE_FILE" "$timestamp" "$DEPLOY_PLATFORM" "$LAST_DEPLOY_BACKUP" <<'PY'
import json, os, sys, tempfile
from pathlib import Path

path = Path(sys.argv[1])
state = dict(last_deployment=sys.argv[2], platform_applied=sys.argv[3] == 'true', backup_path=sys.argv[4])
with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', dir=path.parent, delete=False) as tmp:
    try:
        json.dump(state, tmp, indent=2, ensure_ascii=False)
        tmp.write('\n')
        tmp.flush()
        os.fsync(tmp.fileno())
        tmp.close()
        os.replace(tmp.name, path)
    finally:
        Path(tmp.name).unlink(missing_ok=True)
PY
    then
        log "${GREEN}✓ 状态文件已更新${NC}"
    else
        log "${YELLOW}提示：无法写入状态文件，可能是权限问题${NC}"
    fi
}

# Main execution
main() {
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
    echo -e "${BOLD}${MAGENTA}    ║${NC}${DIM}   部署更新                           ${MAGENTA}${BOLD}║${NC}"
    echo -e "${BOLD}${MAGENTA}    ╚═══════════════════════════════════════╝${NC}"
    echo ""
    log ""
    
    if [ "$DRY_RUN" = true ]; then
        log "${YELLOW}预览模式：仅显示计划，不应用更新。${NC}"
        log ""
    fi
    
    preflight_checks
    log ""
    
    create_backup
    log ""
    
    git_pull
    log ""
    
    if [ "$DEPLOY_PLATFORM" = true ]; then
        apply_platform_update
        log ""
    fi

    if [ "$DEPLOY_PLATFORM" = true ]; then
        patch_runtime_compose
        log ""
        rebuild_containers
        log ""
        run_database_scripts
        log ""
        seed_workbook
        log ""
        if [ "$PREBUILD_IMAGES" = true ]; then
            prebuild_lab_images
            log ""
        else
            log "${DIM}已跳过靶场镜像预构建（首次启动时按需构建）。如需立即全部构建，请传入 --prebuild。${NC}"
            log ""
        fi
        verify_deployment
        log ""
        install_systemd_service
        log ""
    fi

    if [[ $DRY_RUN == true ]]; then
        log "${GREEN}更新预览结束，未执行部署。${NC}"
        return 0
    fi
    update_state
    
    log "${GREEN}========================================${NC}"
    log "${GREEN}部署更新完成！${NC}"
    log "${GREEN}========================================${NC}"
    log ""
    if [ "$DRY_RUN" != true ]; then log "备份位置：$LAST_DEPLOY_BACKUP"; fi
    log "日志文件：$LOG_FILE"
    log "状态文件：$STATE_FILE"
}

# Run main function
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then main "$@"; fi

