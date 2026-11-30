#!/usr/bin/env bash
# Seed database
seed_database() {
    log "${BLUE}正在导入课程初始数据…${NC}"

    cd "$PLATFORM_DIR"

    # Run exactly the checked-out seed once, never an older container copy.
    local seed="$REPO_DIR/platform/scripts/seed_curriculum.py"
    [[ -r $seed ]] || error_exit "找不到可读的课程初始数据脚本。"
    docker compose exec -T backend python - < "$seed" || error_exit "课程数据导入失败。请检查上方错误和数据库连接，不要删除数据卷。"

    log "${GREEN}✓ 数据库初始数据导入完成${NC}"
}
