"""Localized user-facing API messages; wire fields, codes and statuses stay intact."""

import re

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
    "Not your course": "无权访问此课程",
    "User not in scope": "用户不在权限范围内",
    "Invalid start datetime format": "开始时间格式无效",
    "Invalid end datetime format": "结束时间格式无效",
    "Invalid datetime format": "日期时间格式无效",
    "format must be 'pdf' or 'csv'": "格式必须为 'pdf' 或 'csv'",
    "Track slug already exists": "方向标识符已存在",
    "Track not found": "未找到方向",
    "Level not found": "未找到关卡",
    "This workbook opens when its assignment does.": "此学习手册将在作业开放时开放。",
    "Course enrollment required": "需要先加入课程",
    "Course is not active": "课程尚未启用",
    "Course not found": "未找到课程",
    "Admin access required": "需要管理员权限",
    "MFA is already enabled. Disable it first to re-enroll.": "多因素认证已启用，请先关闭后再重新绑定。",
    "No MFA enrollment in progress. Call /mfa/enroll first.": "尚未开始多因素认证绑定，请先调用 /mfa/enroll。",
    "MFA is not enabled": "多因素认证尚未启用",
    "Password is incorrect": "密码错误",
    "Cannot impersonate while already impersonating": "正在以其他用户身份操作，无法再次切换身份",
    "Impersonation requires admin or instructor role": "切换身份需要管理员或教师角色",
    "Only admins can impersonate specific users": "只有管理员可以切换为指定用户",
    "Target user not found": "未找到目标用户",
    "Cannot impersonate admin users": "无法切换为管理员用户",
    "You can only preview your own courses": "只能预览自己管理的课程",
    "Instructors can only view as student": "教师只能以学员身份预览",
    "Only admins can impersonate a global role": "只有管理员可以切换为全局角色",
    "Must specify target_user_id or target_role": "必须指定 target_user_id 或 target_role",
    "Not currently impersonating": "当前未切换身份",
    "Invalid impersonation token": "身份切换令牌无效",
    "Original user not found": "未找到原用户",
    "Original user no longer has impersonation privileges": "原用户已无身份切换权限",
    "Not authorized to manage this course": "无权管理此课程",
    "Could not allocate unique scope token after 100 attempts": "尝试 100 次后仍无法分配唯一的范围令牌",
    "End date must be after start date": "结束日期必须晚于开始日期",
    "Selected instructor not found or does not have instructor/admin role": "未找到所选教师，或其角色不是教师或管理员",
    "Not enrolled in this course": "尚未加入此课程",
    "Cannot toggle active status of an archived course. Unarchive first.": "归档课程不能切换启用状态，请先取消归档。",
    "Invalid invite code or course is not active": "邀请码无效或课程尚未启用",
    "This course has ended": "此课程已结束",
    "Already enrolled in this course": "已经加入此课程",
    "No user IDs provided": "未提供用户 ID",
    "Student not enrolled": "学员尚未加入课程",
    "Lab not assigned to this course": "此靶场未分配给该课程",
    "Student not enrolled in this course": "学员尚未加入此课程",
    "Lab not assigned in this course": "此靶场未分配给该课程",
    "Not authorized": "无权执行此操作",
    "Due date cannot be before the availability date": "截止日期不能早于开放日期",
    "Assignment not found": "未找到作业",
    "Assignment not found in this course": "此课程中未找到该作业",
    "Lab not in this assignment": "此靶场不在该作业中",
    "Only this course's instructor can view a student's attempts": "只有本课程教师可以查看学员的提交记录",
    "Exercise is not assigned to this course": "此练习未分配给该课程",
    "Student is not enrolled in this course": "该学员尚未加入此课程",
    "Too many attempts. Please wait 60 seconds.": "提交次数过多，请等待 60 秒。",
    "Flag is required": "必须填写 Flag",
    "Failed to retrieve hint. Please try again or contact an administrator.": "获取提示失败，请重试或联系管理员。",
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
    "You have already completed this lab!": "你已完成此靶场！",
    "🎉 Congratulations! Flag accepted!": "🎉 恭喜，Flag 正确！",
    "Flags are case-sensitive and must match exactly. Check the format shown in the workbook, usually OCR{...}, with no extra spaces or quotes.": "Flag 区分大小写，必须完全一致。请检查教程中的格式（通常为 OCR{...}），不要添加空格或引号。",
    "Check the letter case; flags are case-sensitive.": "请检查字母大小写；Flag 区分大小写。",
    "Submit the complete flag, including the OCR{...} wrapper.": "请提交完整 Flag，包括 OCR{...} 外层格式。",
    "Drop the surrounding quotes and submit the bare flag.": "请去掉两侧引号后提交 Flag。",
    "No hints available for this lab": "此靶场暂无提示",
    "No more hints available": "没有更多提示",
}

PREFIXES_ZH = {
    "Failed to reset lab: ": "重置靶场失败：",
    "Failed to start lab: ": "启动靶场失败：",
    "Failed to bridge RangeBox: ": "连接 RangeBox 失败：",
    "Invalid Lab YAML: ": "靶场 YAML 无效：",
    "Invalid lab.yaml: ": "lab.yaml 无效：",
    "Invalid compose YAML: ": "Compose YAML 无效：",
    "Invalid YAML: ": "YAML 无效：",
    "Failed to get logs: ": "获取日志失败：",
    "Backup failed: ": "备份失败：",
    "Restore failed: ": "恢复失败：",
    "Report generation failed: ": "生成报告失败：",
    "Cleanup failed: ": "清理失败：",
    "Extraction failed: ": "解压失败：",
    "Chapter not found: ": "未找到章节：",
    "Invalid category. Must be one of: ": "分类无效，必须是以下选项之一：",
    "Invalid visibility: ": "可见范围无效：",
}


def wants_chinese(request) -> bool:
    language = request.headers.get("accept-language", "").strip().lower()
    return not (language.startswith("en") or language.startswith("en-us"))


def _translate_message(message: str) -> str:
    if message.startswith("Value error, "):
        return "值错误：" + _translate_message(message[13:])
    level_match = re.fullmatch(r"Level (\d+) not found", message)
    if level_match:
        return f"未找到关卡 {level_match.group(1)}"
    for prefix, translated in PREFIXES_ZH.items():
        if message.startswith(prefix):
            return translated + message[len(prefix):]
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
