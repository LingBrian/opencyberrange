"""Localized user-facing API messages; wire fields, codes and statuses stay intact."""

MESSAGES_ZH = {
    "Could not validate credentials": "无法验证身份凭据",
    "Inactive user": "用户账号未启用",
    "User not approved": "用户账号尚未通过审核",
    "User account is locked": "用户账号已锁定",
    "Not enough permissions": "权限不足",
    "Instructor access required": "需要教师权限",
    "User not found": "未找到用户",
    "Lab not found": "未找到靶场",
    "Exercise not found": "未找到练习",
    "Session not found": "未找到会话",
    "Lab not found for session": "未找到此会话对应的靶场",
    "Username already exists": "用户名已存在",
    "Email already exists": "电子邮箱已存在",
    "Student ID already exists": "学号已存在",
    "Session is not running": "会话未在运行",
    "Session is not in running state": "会话未处于运行状态",
    "User has no VPN configuration": "用户尚无 VPN 配置",
    "User has no VPN config": "用户尚无 VPN 配置",
    "User has no VPN config - they need to download it first": "用户尚无 VPN 配置，请先下载配置文件",
    "Failed to re-register VPN peer": "重新注册 VPN 对等节点失败",
    "Peer Manager API unavailable": "对等节点管理 API 不可用",
    "Removed conflicting peers but failed to re-add the DB peer": "已移除冲突的对等节点，但重新添加数据库中的对等节点失败",
    "Failed to register peer": "注册对等节点失败",
    "Failed to remove peer": "移除对等节点失败",
    "Cannot remove the WireGuard server peer": "不能移除 WireGuard 服务器对等节点",
    "Name and slug are required": "名称和标识符为必填项",
    "Lab slug already exists": "靶场标识符已存在",
    "Exercise discovery is disabled on this deployment.": "此部署已关闭练习扫描功能。",
    "Labs directory not found": "未找到靶场目录",
    "Backup timed out": "备份超时",
    "Backup not found": "未找到备份",
    "Invalid filename": "文件名无效",
    "filename is required": "文件名为必填项",
    "Restore timed out after 5 minutes": "恢复操作在 5 分钟后超时",
    "A stress test is already running": "压力测试正在运行",
    "Level must be 1, 2, 3, or 4": "测试等级必须为 1、2、3 或 4",
    "Users must be between 1 and 200": "用户数必须在 1 到 200 之间",
    "Stress reporting is not available in this edition": "当前版本不支持压力测试报告",
    "Incorrect username or password": "用户名或密码错误",
    "User account not approved. Please wait for admin approval.": "账号尚未通过审核，请等待管理员批准。",
    "User account is locked. Contact an administrator.": "账号已锁定，请联系管理员。",
    "User account is inactive": "账号未启用",
    "MFA code required": "请输入多因素认证验证码",
    "Invalid MFA code": "多因素认证验证码无效",
    "An account with these credentials already exists": "使用这些信息的账号已存在",
    "An invite code is required to register": "注册需要邀请码",
    "Invalid or expired invite code": "邀请码无效或已过期",
    "Invalid or missing setup token": "初始化令牌无效或缺失",
    "Setup is already in progress": "初始化正在进行中",
    "Setup already completed — users exist": "初始化已完成：已有用户",
    "Setup already completed": "初始化已完成",
    "Username must start with a letter and contain only letters, numbers, underscores, and hyphens": "用户名须以字母开头，只能包含字母、数字、下划线和连字符",
    "Invalid email format": "电子邮箱格式无效",
    "Student ID must contain only letters and numbers": "学号只能包含字母和数字",
    "Password must be at least 8 characters": "密码至少需要 8 个字符",
    "Password must contain at least one uppercase letter": "密码至少需要一个大写字母",
    "Password must contain at least one lowercase letter": "密码至少需要一个小写字母",
    "Password must contain at least one number": "密码至少需要一个数字",
    "Current password is incorrect": "当前密码错误",
    "New password and confirm password do not match": "新密码与确认密码不一致",
    "Not Found": "未找到请求的资源",
    "Module is not enabled": "模块未启用",
    "Action blocked: you are viewing as another user": "当前正在以其他用户身份查看，不能执行此操作",
    "Field required": "此字段为必填项",
    "Setup complete": "初始化完成",
    "Password changed successfully": "密码修改成功",
}


def wants_chinese(request) -> bool:
    language = request.headers.get("accept-language", "").strip().lower()
    return not (language.startswith("en") or language.startswith("en-us"))


def _translate_message(message: str) -> str:
    if message.startswith("Value error, "):
        return "值错误：" + MESSAGES_ZH.get(message[13:], message[13:])
    return MESSAGES_ZH.get(message, message)


def translate_payload(payload):
    if isinstance(payload, str):
        return _translate_message(payload)
    if isinstance(payload, list):
        return [translate_payload(item) for item in payload]
    if isinstance(payload, dict):
        return {
            key: translate_payload(value) if key in {"detail", "msg", "message"} else value
            for key, value in payload.items()
        }
    return payload


def localized_message(message: str, request) -> str:
    return _translate_message(message) if wants_chinese(request) else message
