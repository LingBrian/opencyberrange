#!/usr/bin/env bash
# Shared by installers providing log(), error_exit() and PLATFORM_DIR.
ocr_backend_healthy() {
    local body
    body=$(curl -q --noproxy '*' -fsS --max-time 2 --max-filesize 4096 http://127.0.0.1:8000/health 2>/dev/null) || return 1
    python3 -c 'import sys,json; d=json.load(sys.stdin); sys.exit(not (isinstance(d,dict) and d.get("status")=="healthy" and d.get("database")=="up"))' <<< "$body" 2>/dev/null || return 1
}

# Check every expected service rather than matching the human-readable ps table.
platform_ready() {
    local services name
    services=$(docker compose ps --status running --services) || return 1
    for name in db backend frontend; do
        grep -Fxq "$name" <<< "$services" || return 1
    done
    ocr_backend_healthy || return 1
    curl -q --noproxy '*' -fsS --max-time 2 http://127.0.0.1/ >/dev/null 2>&1
}

wait_for_core_platform() {
    local attempt
    for attempt in {1..12}; do
        if platform_ready; then return 0; fi
        if ((attempt < 12)); then sleep 2; fi
    done
    return 1
}

verify_core_platform() {
    log "${BLUE}正在等待核心平台就绪…${NC}"
    cd "$PLATFORM_DIR"
    if wait_for_core_platform; then
        log "${GREEN}✓ 三个核心服务均在运行，后端健康端点和前端入口可达${NC}"
        return 0
    fi
    docker compose ps --all || true
    error_exit "平台未通过就绪检查。请查看 docker compose logs --tail 100；已有配置和数据卷已保留。"
}
