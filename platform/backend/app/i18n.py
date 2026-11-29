"""Localized user-facing API messages; wire fields, codes and statuses stay intact."""

MESSAGES_ZH = {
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
