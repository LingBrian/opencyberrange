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
    "Input should be a valid integer": "请输入整数",
    "Input should be a valid integer, unable to parse string as an integer": "输入的文本无法解析为整数",
    "Input should be a valid boolean": "请输入布尔值",
    "Input should be a valid boolean, unable to interpret input": "输入内容无法识别为布尔值",
    "Input should be a valid string": "请输入文本",
    "Input should be a valid list": "请输入列表",
    "Input should be a valid dictionary": "请输入键值对象",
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
    "Lab completion reset for this course": "已重置该学员在此课程中的靶场完成记录",
    "Lab environment started": "靶场环境已启动",
    "Lab environment starting": "正在启动靶场环境",
    "Lab stop initiated. Cleanup in progress.": "已开始停止靶场，正在清理资源。",
    "Session extended by 1 hour": "靶场会话已延长 1 小时",
    "Standalone RangeBox launched": "独立 RangeBox 已启动",
    "Standalone RangeBox destroyed": "独立 RangeBox 已销毁",
    "Upload must be a .zip file": "上传文件必须是 .zip 格式",
    "No active lab session found": "未找到正在运行的靶场会话",
    "user_id and lab_slug required": "必须提供 user_id 和 lab_slug",
    "No matching VPN config in the database.": "数据库中没有匹配的 VPN 配置。",
    "This lab is locked. Complete previous labs first.": "此靶场尚未解锁，请先完成之前的靶场。",
    "You can only delete results for your own exercises": "只能删除自己练习的测试结果",
    "Not authorized to view this course": "无权查看此课程",
    "Lab upload is not available in this edition": "当前版本不支持上传靶场",
    "File is not a valid ZIP archive": "文件不是有效的 ZIP 压缩包",
    "File is not a valid ZIP archive.": "文件不是有效的 ZIP 压缩包。",
    "ZIP must contain lab.yaml": "ZIP 压缩包必须包含 lab.yaml",
    "lab.yaml must have a 'name' field": "lab.yaml 必须包含 name 字段",
    "You can only edit your own exercises": "只能编辑自己创建的练习",
    "You can only delete your own exercises": "只能删除自己创建的练习",
    "You can only change visibility of your own exercises": "只能修改自己创建的练习的可见范围",
    "You can only view flags for exercises assigned to your own courses": "只能查看分配到自己课程的练习 Flag",
    "VPN address pool exhausted; contact an administrator.": "VPN 地址池已用尽，请联系管理员。",
    "You already have an active lab session. Please stop it first.": "已有正在运行的靶场会话，请先停止。",
    "Failed to start lab environment. Please try again or contact an administrator.": "启动靶场环境失败，请重试或联系管理员。",
    "Lab session not found": "未找到靶场会话",
    "VPN access is disabled on this platform. Use the RangeBox to reach your labs from the browser.": "此平台未启用 VPN，请通过浏览器中的 RangeBox 访问靶场。",
    "Read-only: cannot provision a VPN config while viewing as another user": "只读预览期间不能为其他用户创建 VPN 配置",
    "Could not allocate a VPN address. Please try again.": "无法分配 VPN 地址，请重试。",
    "Failed to generate VPN configuration": "生成 VPN 配置失败",
    "Failed to launch standalone RangeBox": "启动独立 RangeBox 失败",
    "RangeBox not enabled for this session": "此会话未启用 RangeBox",
    "File too large (max 50 MB)": "文件过大，最大允许 50 MB",
    "No .md files found in the ZIP": "ZIP 压缩包中没有 .md 文件",
    "Docker client unavailable": "Docker 客户端不可用",
    "Could not detect host network — set HOST_NETWORK env var": "无法检测宿主机网络，请设置 HOST_NETWORK 环境变量",
    "Could not detect external interfaces — unable to verify inbound rules": "无法检测外部网卡，因此无法验证入站规则",
    "Gateway DROP rules present inside container": "容器内已有网关流量丢弃规则",
    "Gateway DROP rules not yet applied — will auto-apply within 30s": "网关流量丢弃规则尚未应用，将在 30 秒内自动应用",
    "No Dockerfile found. Exercises typically need a containers/ directory with at least one Dockerfile.": "未找到 Dockerfile。练习通常需要在 containers/ 目录中包含至少一个 Dockerfile。",
    "No 'flag' field in lab.yaml. The exercise won't be completable without a flag for students to submit.": "lab.yaml 中缺少 flag 字段。没有可供学员提交的 Flag，此练习将无法完成。",
    "No 'test.steps' in lab.yaml. The automated tester can only perform generic checks without custom solve steps.": "lab.yaml 中缺少 test.steps。没有自定义解题步骤时，自动测试器只能执行通用检查。",
    "lab.yaml must have a 'name' field.": "lab.yaml 必须包含 name 字段。",
    "docker-compose.yml must define at least one service.": "docker-compose.yml 必须定义至少一个服务。",
    "Lab directory already exists on disk. If re-uploading, delete the existing exercise first.": "靶场目录已存在；如果要重新上传，请先删除已有练习。",
    "No settings to update": "没有需要更新的设置",
    "Course deleted": "课程已删除",
    "Student removed from course": "已将学员移出课程",
    "Lab removed from course": "已从课程移除靶场",
    "Lab order updated": "靶场顺序已更新",
    "Course lab updated": "课程靶场已更新",
    "Assignment order updated": "作业顺序已更新",
    "Assignment updated": "作业已更新",
    "Assignment deleted": "作业已删除",
    "Lab removed from assignment": "已从作业移除靶场",
    "No labs specified": "未指定靶场",
    "Session terminated": "会话已终止",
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
    "Failed to delete user: a database constraint blocked it.": "删除用户失败：数据库约束阻止了此操作。",
    "Invalid lab.yaml syntax: ": "lab.yaml 语法无效：",
    "Invalid docker-compose.yml syntax: ": "docker-compose.yml 语法无效：",
    "Unsafe path in ZIP: ": "ZIP 中包含不安全路径：",
    "Path traversal detected: ": "检测到路径遍历：",
}


def wants_chinese(request) -> bool:
    # Select among the two supported languages; explicit ranges override '*'.
    # Equal weights retain header order. No usable preference keeps zh-CN.
    preferences = {}
    for index, item in enumerate(request.headers.get("accept-language", "").lower().split(",")):
        match = re.fullmatch(r"\s*(en|zh|\*)(?:-([a-z0-9]+(?:-[a-z0-9]+)*))?\s*(?:;\s*q\s*=\s*(0(?:\.\d{0,3})?|1(?:\.0{0,3})?))?\s*", item)
        if not match or (match[1] == "*" and match[2]):
            continue
        score = (float(match[3] or 1), -index)
        preferences[match[1]] = max(score, preferences.get(match[1], (-1, 0)))
    fallback = preferences.get("*", (0, 0))
    zh = preferences.get("zh", fallback)
    en = preferences.get("en", fallback)
    return en[0] == 0 or zh >= en


def _translate_message(message: str) -> str:
    length = re.fullmatch(r'String should have at (least|most) (\d+) characters?', message)
    if length:
        return f"文本长度{'至少' if length[1] == 'least' else '最多'}为 {length[2]} 个字符"
    updated_match = re.fullmatch(r"Updated (\d+) settings", message)
    if updated_match:
        return f"已更新 {updated_match.group(1)} 项设置"
    enrolled_match = re.fullmatch(r"Enrolled in (.+)", message)
    if enrolled_match:
        return f"已加入课程 {enrolled_match.group(1)}"
    assigned_match = re.fullmatch(r"(\d+) lab\(s\) assigned", message)
    if assigned_match:
        return f"已分配 {assigned_match.group(1)} 个靶场"
    added_match = re.fullmatch(r"(\d+) lab\(s\) added to assignment", message)
    if added_match:
        return f"已将 {added_match.group(1)} 个靶场加入作业"
    if message.startswith("Value error, "):
        return "值错误：" + _translate_message(message[13:])
    level_match = re.fullmatch(r"Level (\d+) not found", message)
    if level_match:
        return f"未找到关卡 {level_match.group(1)}"
    lab_match = re.fullmatch(r"Lab '([^']+)' not found", message)
    if lab_match:
        return f"未找到靶场“{lab_match.group(1)}”"
    visibility_match = re.fullmatch(
        r"Lab visibility is '([^']+)', not 'pending_public'\. Nothing to (approve|reject)\.",
        message,
    )
    if visibility_match:
        action = "批准" if visibility_match.group(2) == "approve" else "驳回"
        return f"靶场当前可见范围为“{visibility_match.group(1)}”，不是“pending_public”，无法{action}。"
    delete_level_match = re.fullmatch(
        r"Cannot delete level with (\d+) assigned labs\. Reassign or remove labs first\.", message
    )
    if delete_level_match:
        return f"该关卡仍分配了 {delete_level_match.group(1)} 个靶场，请先重新分配或移除靶场。"
    active_images_match = re.fullmatch(
        r"Cannot delete images while (\d+) active session\(s\) are using this exercise", message
    )
    if active_images_match:
        return f"仍有 {active_images_match.group(1)} 个运行中的会话使用此练习，无法删除镜像"
    active_lab_match = re.fullmatch(
        r"Cannot delete: (\d+) active session\(s\) exist for this exercise", message
    )
    if active_lab_match:
        return f"无法删除：此练习仍有 {active_lab_match.group(1)} 个运行中的会话"
    zip_size_match = re.fullmatch(r"ZIP too large \(limit (\d+) MB\)", message)
    if zip_size_match:
        return f"ZIP 文件过大，最大允许 {zip_size_match.group(1)} MB"
    slug_match = re.fullmatch(
        r"An exercise with slug '([^']+)' already exists\. Choose a different name or delete the existing exercise first\.",
        message,
    )
    if slug_match:
        return f"标识符为“{slug_match.group(1)}”的练习已存在，请更换名称或先删除已有练习。"
    if message.startswith("Failed to delete user: a database constraint blocked it. Records in '"):
        table = message.split("Records in '", 1)[1].split("'", 1)[0]
        return f"删除用户失败：数据库约束阻止了此操作。“{table}”中的记录仍引用该账号。"
    size_match = re.fullmatch(
        r"(ZIP file|Uncompressed size) too large \((\d+) MB\)\. Maximum is (\d+) MB\.",
        message,
    )
    if size_match:
        label = "ZIP 文件" if size_match.group(1) == "ZIP file" else "解压后内容"
        return f"{label}过大（{size_match.group(2)} MB），最大允许 {size_match.group(3)} MB。"
    required_match = re.fullmatch(
        r"Missing required file: ([^\.]+(?:\.[^\.]+)?)\. Your ZIP must contain both lab\.yaml and docker-compose\.yml\.",
        message,
    )
    if required_match:
        return f"缺少必需文件：{required_match.group(1)}。ZIP 必须同时包含 lab.yaml 和 docker-compose.yml。"
    difficulty_match = re.fullmatch(
        r"Unknown difficulty '([^']+)'\. Valid values: ([^.]+)\. Defaulting to 'beginner'\.",
        message,
    )
    if difficulty_match:
        return f"难度“{difficulty_match.group(1)}”无效。可选值：{difficulty_match.group(2)}。已改用 beginner。"
    service_ip_match = re.fullmatch(
        r"Service '([^']+)' missing 'labels\.ip_offset'\. Container won't get a static IP address\.",
        message,
    )
    if service_ip_match:
        return f"服务“{service_ip_match.group(1)}”缺少 labels.ip_offset，容器将没有静态 IP 地址。"
    service_context_match = re.fullmatch(
        r"Service '([^']+)' build context '([^']+)' not found in ZIP\.", message
    )
    if service_context_match:
        return f"ZIP 中没有服务“{service_context_match.group(1)}”的构建上下文“{service_context_match.group(2)}”。"
    generated_slug_match = re.fullmatch(
        r"Generated slug '([^']+)' is invalid\. Lab name must start with a letter and contain only letters, numbers, spaces, and hyphens\.",
        message,
    )
    if generated_slug_match:
        return f"生成的标识符“{generated_slug_match.group(1)}”无效。练习名称须以字母开头，只能包含字母、数字、空格和连字符。"
    instructor_visibility_match = re.fullmatch(
        r"Instructors can set visibility to: ([^.]+)\. To make an exercise public, set it to 'pending_public' for admin review\.",
        message,
    )
    if instructor_visibility_match:
        return (f"教师可设置的可见范围为：{instructor_visibility_match.group(1)}。"
                "如需公开练习，请先设为 pending_public，等待管理员审核。")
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
