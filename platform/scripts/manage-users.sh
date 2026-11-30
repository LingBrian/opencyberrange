#!/bin/bash
# OpenCyberRange - User Management Script
# Allows resetting passwords and changing user roles

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
# Auto-detect from script location (scripts/ is inside platform/)
PLATFORM_DIR="${PLATFORM_DIR:-$(cd "$(dirname "$0")/.." && pwd)}"
LOG_FILE="$PLATFORM_DIR/.backups/user-management.log"

# Logging function
log() {
    echo -e "$1" | tee -a "$LOG_FILE"
}

# Error handling
error_exit() {
    log "${RED}错误：$1${NC}"
    exit 1
}

# Check if platform directory exists
if [ ! -d "$PLATFORM_DIR" ]; then
    error_exit "未找到平台目录：$PLATFORM_DIR"
fi

# Check if docker-compose.yml exists
if [ ! -f "$PLATFORM_DIR/docker-compose.yml" ]; then
    error_exit "在 $PLATFORM_DIR 中未找到 docker-compose.yml"
fi

cd "$PLATFORM_DIR"

# Generate password hash
generate_password_hash() {
    local password="$1"
    
    # Check if backend container is running
    if ! docker compose ps backend | grep -q "Up"; then
        error_exit "后端容器未运行，请执行：docker compose up -d backend"
    fi
    
    # Try to generate hash
    local hash=$(docker compose exec -T backend python3 -c "
from passlib.context import CryptContext
pwd_context = CryptContext(schemes=['bcrypt'], deprecated='auto')
print(pwd_context.hash('$password'))
" 2>&1)
    
    # Check if hash was generated (should start with $2b$)
    if [[ "$hash" =~ ^\$2b\$ ]]; then
        echo "$hash"
    else
        error_exit "生成密码哈希失败：$hash"
    fi
}

# List all users
list_users() {
    log "${BLUE}当前用户：${NC}"
    log ""
    docker compose exec -T db psql -U labuser -d labdb -c "
SELECT
    id,
    username,
    email,
    student_id,
    role,
    is_admin,
    is_approved,
    is_locked,
    failed_attempts,
    created_at
FROM users
ORDER BY id;
" 2>&1 | tee -a "$LOG_FILE"
    log ""
}

# Reset user password
reset_password() {
    local username="$1"
    local new_password="$2"
    
    if [ -z "$username" ] || [ -z "$new_password" ]; then
        error_exit "必须填写用户名和密码"
    fi
    
    # Check if user exists
    local user_exists=$(docker compose exec -T db psql -U labuser -d labdb -t -c "SELECT COUNT(*) FROM users WHERE username = '$username';" 2>/dev/null | tr -d ' ')
    if [ "$user_exists" != "1" ]; then
        error_exit "未找到用户：$username"
    fi
    
    log "${BLUE}正在生成密码哈希…${NC}"
    local hash=$(generate_password_hash "$new_password")
    
    if [ -z "$hash" ]; then
        error_exit "生成密码哈希失败"
    fi
    
    log "${BLUE}正在重置用户 $username 的密码…${NC}"
    
    # Use psql with proper escaping for the hash (which contains $ characters)
    # We'll use a here-document to avoid shell escaping issues
    docker compose exec -T db psql -U labuser -d labdb <<EOF
UPDATE users 
SET 
    hashed_password = '$hash',
    is_locked = false,
    failed_attempts = 0,
    locked_at = NULL
WHERE username = '$username';
EOF
    
    if [ $? -ne 0 ]; then
        error_exit "无法更新数据库中的密码"
    fi
    
    # Verify the password was updated
    local stored_hash=$(docker compose exec -T db psql -U labuser -d labdb -t -A -c "SELECT hashed_password FROM users WHERE username = '$username';" 2>/dev/null | head -n1)
    
    if [ -z "$stored_hash" ]; then
        error_exit "无法验证密码更新结果"
    fi
    
    log "${GREEN}✓ 用户 $username 的密码已重置${NC}"
    log "${YELLOW}新密码已设置；为避免泄露，日志中不显示明文密码。${NC}"
    
    # Test password verification (only if backend is running)
    if docker compose ps backend 2>/dev/null | grep -q "Up"; then
        log "${BLUE}正在验证密码哈希…${NC}"
        local verify_result=$(docker compose exec -T backend python3 <<PYTHON_SCRIPT 2>&1
from passlib.context import CryptContext
import sys

pwd_context = CryptContext(schemes=['bcrypt'], deprecated='auto')
password = '''$new_password'''
stored_hash = '''$stored_hash'''

try:
    if pwd_context.verify(password, stored_hash):
        print('OK')
        sys.exit(0)
    else:
        print('FAIL')
        sys.exit(1)
except Exception as e:
    print(f'ERROR: {e}')
    sys.exit(1)
PYTHON_SCRIPT
)
        
        if [[ "$verify_result" == *"OK"* ]]; then
            log "${GREEN}✓ 密码验证成功${NC}"
        else
            log "${YELLOW}⚠ 提示：暂时无法验证密码，后端可能正在重启${NC}"
            log "${YELLOW}密码已重置，请尝试登录确认。${NC}"
        fi
    else
        log "${YELLOW}⚠ 提示：后端容器未运行，跳过验证${NC}"
        log "${YELLOW}密码已重置，请启动后端并尝试登录确认。${NC}"
    fi
}

# Change user role
change_role() {
    local username="$1"
    local is_admin="$2"
    local is_approved="$3"
    local is_active="$4"
    local role="$5"

    if [ -z "$username" ]; then
        error_exit "必须填写用户名"
    fi

    log "${BLUE}正在更新用户 $username 的角色…${NC}"

    local sql="UPDATE users SET"
    local updates=()

    if [ -n "$role" ]; then
        updates+=("role = '$role'")
        # Keep is_admin in sync
        if [ "$role" = "admin" ]; then
            updates+=("is_admin = true")
        else
            updates+=("is_admin = false")
        fi
    elif [ -n "$is_admin" ]; then
        updates+=("is_admin = $is_admin")
        # Keep role in sync
        if [ "$is_admin" = "true" ]; then
            updates+=("role = 'admin'")
        else
            updates+=("role = 'student'")
        fi
    fi

    if [ -n "$is_approved" ]; then
        updates+=("is_approved = $is_approved")
    fi

    # Only update is_active if column exists (check first)
    if [ -n "$is_active" ]; then
        local has_is_active=$(docker compose exec -T db psql -U labuser -d labdb -t -c "
            SELECT COUNT(*) FROM information_schema.columns
            WHERE table_name='users' AND column_name='is_active';
        " 2>/dev/null | tr -d ' ')

        if [ "$has_is_active" = "1" ]; then
            updates+=("is_active = $is_active")
        else
            log "${YELLOW}提示：数据库中不存在 is_active 列，已跳过${NC}"
        fi
    fi

    if [ ${#updates[@]} -eq 0 ]; then
        error_exit "未指定角色更改"
    fi

    sql="$sql $(IFS=,; echo "${updates[*]}") WHERE username = '$username';"

    docker compose exec -T db psql -U labuser -d labdb -c "$sql" > /dev/null 2>&1

    local updated=$(docker compose exec -T db psql -U labuser -d labdb -t -c "SELECT COUNT(*) FROM users WHERE username = '$username';" | tr -d ' ')

    if [ "$updated" = "1" ]; then
        log "${GREEN}✓ 用户 $username 的角色已更新${NC}"
    else
        error_exit "未找到用户：$username"
    fi
}

# Unlock user account
unlock_user() {
    local username="$1"
    
    if [ -z "$username" ]; then
        error_exit "必须填写用户名"
    fi
    
    log "${BLUE}正在解锁用户 $username 的账号…${NC}"
    
    docker compose exec -T db psql -U labuser -d labdb <<EOF
UPDATE users 
SET 
    is_locked = false,
    failed_attempts = 0,
    locked_at = NULL
WHERE username = '$username';
EOF
    
    if [ $? -eq 0 ]; then
        log "${GREEN}✓ 用户 $username 的账号已解锁${NC}"
    else
        error_exit "解锁用户账号失败"
    fi
}

# Fix user (reset password, unlock, and approve in one operation)
fix_user() {
    local username="$1"
    local new_password="$2"
    
    if [ -z "$username" ] || [ -z "$new_password" ]; then
        error_exit "必须填写用户名和密码"
    fi
    
    # Check if user exists
    local user_exists=$(docker compose exec -T db psql -U labuser -d labdb -t -c "SELECT COUNT(*) FROM users WHERE username = '$username';" 2>/dev/null | tr -d ' ')
    if [ "$user_exists" != "1" ]; then
        error_exit "未找到用户：$username"
    fi
    
    log "${BLUE}正在修复用户 $username 的账号…${NC}"
    log "${BLUE}将重置密码、解锁账号并批准用户${NC}"
    
    # Generate password hash
    log "${BLUE}正在生成密码哈希…${NC}"
    local hash=$(generate_password_hash "$new_password")
    
    if [ -z "$hash" ]; then
        error_exit "生成密码哈希失败"
    fi
    
    # Update user with all fixes
    docker compose exec -T db psql -U labuser -d labdb <<EOF
UPDATE users 
SET 
    hashed_password = '$hash',
    is_locked = false,
    failed_attempts = 0,
    locked_at = NULL,
    is_approved = true
WHERE username = '$username';
EOF
    
    if [ $? -ne 0 ]; then
        error_exit "无法更新数据库中的用户"
    fi
    
    # Verify password
    log "${BLUE}正在验证密码哈希…${NC}"
    local stored_hash=$(docker compose exec -T db psql -U labuser -d labdb -t -A -c "SELECT hashed_password FROM users WHERE username = '$username';" 2>/dev/null | head -n1)
    
    local verify_result=$(docker compose exec -T backend python3 <<PYTHON_SCRIPT
from passlib.context import CryptContext
import sys

pwd_context = CryptContext(schemes=['bcrypt'], deprecated='auto')
password = '''$new_password'''
stored_hash = '''$stored_hash'''

try:
    if pwd_context.verify(password, stored_hash):
        print('OK')
        sys.exit(0)
    else:
        print('FAIL')
        sys.exit(1)
except Exception as e:
    print(f'ERROR: {e}')
    sys.exit(1)
PYTHON_SCRIPT
)
    
    if [[ "$verify_result" == *"OK"* ]]; then
        log "${GREEN}✓ 用户 $username 的账号已修复${NC}"
        log "${GREEN}✓ 密码已重置、账号已解锁且用户已获批准${NC}"
        log "${GREEN}✓ 密码验证成功${NC}"
        log "${YELLOW}新密码已设置；为避免泄露，日志中不显示明文密码。${NC}"
    else
        log "${RED}⚠ 警告：密码验证失败${NC}"
        log "${YELLOW}用户已更新，但验证出现问题，请尝试登录确认。${NC}"
    fi
}

# Create new user
create_user() {
    local username="$1"
    local email="$2"
    local student_id="$3"
    local password="$4"
    local is_admin="${5:-false}"
    local is_approved="${6:-true}"
    
    if [ -z "$username" ] || [ -z "$email" ] || [ -z "$student_id" ] || [ -z "$password" ]; then
        error_exit "必须填写用户名、邮箱、学号和密码"
    fi
    
    # Check if user already exists
    local existing=$(docker compose exec -T db psql -U labuser -d labdb -t -c "SELECT COUNT(*) FROM users WHERE username = '$username';" 2>/dev/null | tr -d ' ')
    if [ "$existing" = "1" ]; then
        error_exit "用户 $username 已存在，请使用菜单第 2 项重置密码。"
    fi
    
    log "${BLUE}正在创建用户：$username${NC}"
    
    local hash=$(generate_password_hash "$password")
    
    if [ -z "$hash" ]; then
        error_exit "生成密码哈希失败"
    fi
    
    # Check if is_active column exists
    local has_is_active=$(docker compose exec -T db psql -U labuser -d labdb -t -c "
        SELECT COUNT(*) FROM information_schema.columns 
        WHERE table_name='users' AND column_name='is_active';
    " 2>/dev/null | tr -d ' ')
    
    # Determine role from is_admin flag
    local role="student"
    if [ "$is_admin" = "true" ]; then
        role="admin"
    fi

    # Use here-document to avoid shell escaping issues with hash
    if [ "$has_is_active" = "1" ]; then
        docker compose exec -T db psql -U labuser -d labdb <<EOF
INSERT INTO users (username, email, student_id, hashed_password, is_admin, is_approved, is_active, is_locked, failed_attempts, role)
VALUES ('$username', '$email', '$student_id', '$hash', $is_admin, $is_approved, true, false, 0, '$role');
EOF
    else
        docker compose exec -T db psql -U labuser -d labdb <<EOF
INSERT INTO users (username, email, student_id, hashed_password, is_admin, is_approved, is_locked, failed_attempts, role)
VALUES ('$username', '$email', '$student_id', '$hash', $is_admin, $is_approved, false, 0, '$role');
EOF
    fi
    
    if [ $? -ne 0 ]; then
        error_exit "无法在数据库中创建用户"
    fi
    
    local created=$(docker compose exec -T db psql -U labuser -d labdb -t -c "SELECT COUNT(*) FROM users WHERE username = '$username';" 2>/dev/null | tr -d ' ')
    
    if [ "$created" = "1" ]; then
        log "${GREEN}✓ 用户 $username 已创建${NC}"
        
        # Verify password hash
        log "${BLUE}正在验证密码哈希…${NC}"
        local stored_hash=$(docker compose exec -T db psql -U labuser -d labdb -t -A -c "SELECT hashed_password FROM users WHERE username = '$username';" 2>/dev/null | head -n1)
        
        local verify_result=$(docker compose exec -T backend python3 <<PYTHON_SCRIPT
from passlib.context import CryptContext
import sys

pwd_context = CryptContext(schemes=['bcrypt'], deprecated='auto')
password = '''$password'''
stored_hash = '''$stored_hash'''

try:
    if pwd_context.verify(password, stored_hash):
        print('OK')
        sys.exit(0)
    else:
        print('FAIL')
        sys.exit(1)
except Exception as e:
    print(f'ERROR: {e}')
    sys.exit(1)
PYTHON_SCRIPT
)
        
        if [[ "$verify_result" == *"OK"* ]]; then
            log "${GREEN}✓ 密码验证成功${NC}"
        else
            log "${RED}⚠ 警告：密码验证失败${NC}"
            log "${YELLOW}用户已创建，但验证出现问题，请尝试登录确认。${NC}"
        fi
    else
        error_exit "创建用户失败（验证未通过）"
    fi
}

# Show menu
show_menu() {
    log ""
    log "${CYAN}========================================${NC}"
    log "${CYAN}OpenCyberRange - 用户管理${NC}"
    log "${CYAN}========================================${NC}"
    log ""
    log "1) 列出所有用户"
    log "2) 重置用户密码"
    log "3) 设置用户角色（student/instructor/admin）"
    log "4) 批准用户"
    log "5) 取消批准用户"
    log "6) 启用用户"
    log "7) 停用用户"
    log "8) 解锁用户账号"
    log "9) 创建用户"
    log "10) 修复用户（重置密码、解锁并批准）"
    log "11) 退出"
    log ""
}

# Main menu loop
main() {
    while true; do
        show_menu
        read -p "请选择操作 [1-11]：" choice
        
        case $choice in
            1)
                list_users
                read -p "按回车键继续…"
                ;;
            2)
                log ""
                read -p "请输入用户名：" username
                read -sp "请输入新密码：" password
                log ""
                reset_password "$username" "$password"
                log ""
                read -p "按回车键继续…"
                ;;
            3)
                log ""
                read -p "请输入用户名：" username
                log "可用角色：student、instructor、admin"
                read -p "请输入角色：" role_choice
                if [[ "$role_choice" =~ ^(student|instructor|admin)$ ]]; then
                    change_role "$username" "" "" "" "$role_choice"
                else
                    log "${RED}角色无效，必须为 student、instructor 或 admin${NC}"
                fi
                log ""
                read -p "按回车键继续…"
                ;;
            4)
                log ""
                read -p "请输入用户名：" username
                change_role "$username" "" "true" ""
                log ""
                read -p "按回车键继续…"
                ;;
            5)
                log ""
                read -p "请输入用户名：" username
                change_role "$username" "" "false" ""
                log ""
                read -p "按回车键继续…"
                ;;
            6)
                log ""
                read -p "请输入用户名：" username
                change_role "$username" "" "" "true"
                log ""
                read -p "按回车键继续…"
                ;;
            7)
                log ""
                read -p "请输入用户名：" username
                change_role "$username" "" "" "false"
                log ""
                read -p "按回车键继续…"
                ;;
            8)
                log ""
                read -p "请输入用户名：" username
                unlock_user "$username"
                log ""
                read -p "按回车键继续…"
                ;;
            9)
                log ""
                read -p "请输入用户名：" username
                read -p "请输入邮箱：" email
                read -p "请输入学号：" student_id
                read -sp "请输入密码：" password
                log ""
                log "可用角色：student、instructor、admin"
                read -p "请输入角色（默认 student）：" role_choice
                role_choice="${role_choice:-student}"
                is_admin="false"
                if [ "$role_choice" = "admin" ]; then
                    is_admin="true"
                fi
                create_user "$username" "$email" "$student_id" "$password" "$is_admin"
                # Set the role explicitly if instructor
                if [ "$role_choice" = "instructor" ]; then
                    change_role "$username" "" "" "" "instructor"
                fi
                log ""
                read -p "按回车键继续…"
                ;;
            10)
                log ""
                read -p "请输入用户名：" username
                read -sp "请输入新密码：" password
                log ""
                fix_user "$username" "$password"
                log ""
                read -p "按回车键继续…"
                ;;
            11)
                log "${BLUE}正在退出…${NC}"
                exit 0
                ;;
            *)
                log "${RED}选项无效，请选择 1 到 11。${NC}"
                read -p "按回车键继续…"
                ;;
        esac
    done
}

# Run main function
main "$@"

