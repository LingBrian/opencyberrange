# 第二阶段本地化进度

前端采用 Vue I18n 11；语言资源集中在 `platform/frontend/src/locales/`，默认简体中文，可在页面右上角切换英语。选择保存在浏览器本地存储中，刷新后保持。前端请求通过 `Accept-Language` 告知后端语言偏好。

已处理登录、注册、初始化向导、密码修改、侧边导航、学员仪表盘、VPN 连接教程与故障排查、练习列表、练习详情、课程列表、个人资料、待审批列表、只读预览提示、手册列表、首次引导、预构建提示和 RangeBox 工具栏。后端将常见认证、初始化及参数校验错误的 `detail` / `msg` 翻译为中文，保留 HTTP 状态、错误代码及 JSON 字段名。安装脚本的主菜单、部署场景菜单、平台管理菜单和平台安装器菜单已汉化。

检查命令：

```bash
cd platform/frontend
npm ci
npm run check:i18n
npm run audit:i18n
npm run build
```

`audit:i18n` 仅列出 Vue 模板中的英文候选文本，需人工辨别命令、协议字段及品牌名称。当前仍有约 44 处候选项，多数是 VPN、Flag、配置示例和测试器标识等技术文本。管理员页面、教师面板、工单、ICS 覆盖面板与评分报告的静态文案已接入多语言资源。教师面板的课程、作业、练习操作提示已接入多语言资源，日期按界面语言和浏览器本地时区展示。管理员页面的交互提示及后端返回的动态内容仍需核对，其余后端 API 提示及 Shell 进度/错误信息也未全部翻译。第二阶段尚未完成，不能将当前版本称作完整汉化。

前端 Docker 构建阶段使用 Node 22，以满足当前 Vue I18n 与 `marked` 的运行时要求。本机已实际执行 `docker build --build-arg NPM_CONFIG_REGISTRY=https://registry.npmmirror.com -t ocr-i18n-test:frontend platform/frontend` 并成功完成 Vite 编译。加入 `.dockerignore` 后，Docker 发送的前端构建上下文约为 421 kB；这是本机观测值，不代表其他环境的耗时或带宽。

报告和练习测试器的本地时间由后端 `TZ` 环境变量控制。生产 Compose 默认使用 `Asia/Shanghai`，可在 `.env` 中修改；后端镜像包含 `tzdata`，未配置时回退到 UTC。前端日期使用浏览器本地时区。

本轮将练习提交结果、Flag 格式提示和提示解锁倒计时等后端正常响应按 `Accept-Language` 返回中英文；学员界面区分“没有任何提示”和“提示已全部用完”。`platform/labs/Web/web-1-4-header-analysis/lab.yaml` 的名称、简介、学习目标、场景及六条提示已翻译。该文件的 Flag、测试命令与匹配条件、提示解锁时间保持原值；已用 YAML 解析及字段对比检查。靶场内容由 `lab.yaml` 导入数据库，因此已有部署需重新运行靶场发现/同步流程才能看到更新。该靶场的 README 和其他靶场、手册仍待翻译。

随后翻译了 `platform/labs/Web/web-1-5-subdomain-discovery/lab.yaml` 的名称、简介、目标、场景及六条提示，保留无 DNS 服务这一关键限制。YAML 解析通过，Flag、测试命令、匹配条件和解锁时间与原文件一致。安装脚本阶段 8 的健康检查项和结果汇总已汉化；后端时区检查改为验证容器 `TZ` 配置有效，不再错误要求后端必须处于 UTC。安装脚本已通过 Git Bash 语法检查，尚未在目标 Linux 服务器执行完整安装或健康检查。

`platform/labs/Web/web-1-5-subdomain-discovery/README.md` 的环境限制、学习目标、操作步骤、故障排查和总结已汉化。代码块中的命令和示例输出保持原值，代码注释已翻译；已对比修改前后的代码块及命令行。`web-1-4-header-analysis/README.md`、其他靶场和手册仍待处理。

新增 `cd platform/frontend && npm run audit:labs -- --verify-diff`：扫描 121 个 `lab.yaml` 与 99 份靶场 README，列出仍需人工核对的英文候选行，并比较当前改动与 HEAD，检查 Flag、命令、匹配条件、解锁时间及其他非展示字段是否保持原值。`--details` 显示逐条位置，`--strict` 在发现候选行时返回非零状态。该检查以文字特征筛选，技术术语和代码示例可能产生误报，不能仅凭候选数认定完成。新增脚本所需的 `js-yaml` 已声明为前端开发依赖。Web 入门靶场 1.1、1.2、1.3 的 YAML 展示内容已翻译，受保护配置对比通过。其 README 和大量其他教学内容仍待处理。

安装链路继续汉化了 `setup-wstunnel.sh`、`generate-self-signed-cert.sh`、`prebuild-labs.sh`、`install-platform.sh` 和 `deploy-updates.sh` 的主要交互、进度、错误及结果信息；保留服务名、命令参数、环境变量及预构建进度 JSON 字段。相关脚本已通过 Git Bash 语法检查，预构建脚本的 `--help` 输出已实际检查。后端 `main.py` 中由中间件直接返回的文档访问、模块开关和身份预览限制错误已按请求语言本地化。尚未在目标 Linux/Docker 环境执行完整安装与更新。

平台侧 `platform/scripts/deploy-wiki.sh`、`init_database.sh`、`harden-firewall.sh`、`manage-users.sh` 的主要交互提示也已汉化，并通过 Git Bash 语法检查。用户管理脚本不再向日志输出新密码明文。其余安全检查等辅助脚本及后端动态提示仍需逐项核对。

后端补充了教师上传、修改和删除练习时的反馈、ZIP 校验警告、靶场启动/停止/续期及 RangeBox 启停反馈；课程加入、靶场分配、作业管理和平台设置操作的成功消息也根据 `Accept-Language` 返回中英文。保留响应字段、状态码和机器可读值。当前 Windows 环境没有 Python 或 Docker 命令，后端集成测试及容器测试尚无法在本机执行。

Web 方向的 `web-1-8-traversal-scavenger-hunt`、`web-2-5-filtered-injection` 和 `web-3-1-hidden-login-discovery` 已翻译 YAML 展示字段和对应 README。`audit:labs -- --verify-diff` 确认修改的 YAML 中 Flag、测试命令、匹配条件和提示解锁时间保持原值。扫描仍发现约 1.95 万行英文候选内容，涉及 200 多个靶场文件；候选中包含命令、代码和技术术语，仍需人工逐份核对。第二阶段尚未完成。

继续翻译了 `web-1-7-directory-traversal`、`web-2-2-insecure-api-endpoints`、`web-2-3-command-injection` 的 YAML 名称、简介、目标、场景及提示。三份配置的受保护字段对比通过；当前靶场审计仍有约 1.94 万行英文候选文本。

安全辅助脚本 `scripts/security/` 中的靶场隔离规则应用与检查、探测脚本，以及 Docker 用户命名空间配置与逃逸测试脚本的操作提示已汉化；保留 `PASS` / `FAIL` / `SKIP`、命令参数和规则表达式。主安装脚本 `setup-range-server.sh` 中遗漏的状态提示也已翻译。六份脚本通过 Git Bash 的 `bash -n` 检查；没有在 Windows 本机执行会修改 Docker、iptables 或 systemd 的操作。

管理员后端继续覆盖用户审核、解锁、密码重置、强制登出、删除，以及靶场重置、更新、公开审核和批量启停的成功反馈。英文请求保留原有英文消息，中文请求返回对应中文；用户名、靶场名和计数字段仍按原响应格式提供。后端 Python 测试仍待有 Python 环境的主机执行。

管理员会话操作又补齐了单条及批量终止、失效会话重置、VPN 重新同步、对等节点整理和历史记录清除的动态反馈。VPN 对等节点整理的预演与实际执行提示分别表达，`apply`、计数和报告字段仍保留。

Web 方向现有的 16 份 `lab.yaml` 已完成名称、简介、目标、场景、提示及测试步骤展示名称的翻译。审计中仅余 7 行英文候选，均是提示里的命令或参数示例；命令、Flag、预期结果、提示时间及其他受保护配置没有被改动。本轮修改的 11 份 Web YAML 通过 `audit:labs -- --verify-diff`。这不代表 Web 教学文档完成：大量 README 及课程手册仍有英文内容。

Web 教学文档又完成 `web-2-4-api-enumeration-gauntlet/README.md` 和 `web-3-2-sql-injection-to-shell/README.md`。审计未发现这两份 README 中剩余的英文叙述候选；代码命令、接口路径、令牌和 Flag 示例保持原值。

Linux 方向六份较短的 README 已汉化：SNMP 线索追踪、服务排查、盲测渗透测试、三级跳转、黑盒 CTF 和 SMB 凭据搜索。审计中仅黑盒 CTF 的主机名表格仍被标为英文候选，主机名是测试环境标识，予以保留。对应 Linux `lab.yaml` 的展示内容仍需继续处理。

上述 Linux 练习中，`linux-2-10-snmp-breadcrumb-trail`、`linux-1-8-service-triage` 和 `linux-2-9-smb-credential-hunt` 的 YAML 展示字段与测试步骤名称也已翻译。三份配置的受保护字段对比通过。

Windows 方向的两份较短评估配置 `windows-10-1-network-enumeration-assessment` 和 `windows-10-2-midterm-assessment` 已翻译名称、简介、目标、场景、提示、凭据说明及测试步骤名称。两份 YAML 的受保护字段对比通过；对应教学 README 和其他 Windows 靶场仍需处理。
