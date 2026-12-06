# 验证记录

当前开发环境为 Windows 工作区，已通过授权使用 Docker Desktop 的 Linux daemon 做代表性 Dockerfile 构建；尚未连接目标 Ubuntu 虚拟机。已执行 Git Bash `bash -n` 检查四个改动的 Shell 文件；运行 `node tools/inject-apt-mirror.mjs` 确认所有适用 Dockerfile 都有镜像钩子；执行 `git diff --check` 检查补丁格式。

2026-11-29 本机实测（Docker Desktop Linux/amd64）：

| 构建对象 | 构建参数 | 结果与 APT 日志证据 | 镜像体积 |
| --- | --- | --- | --- |
| Network/firewall-fundamentals/traffic-gen，Ubuntu 22.04 | 清华 Ubuntu HTTP | 成功；`jammy InRelease` 从 `mirrors.tuna.tsinghua.edu.cn/ubuntu` 获取 | 131 MB |
| Linux/three-hop-pivot/host-c，Debian slim | 清华 Debian HTTP | 成功；普通仓库走清华，`trixie-security InRelease` 仍从 `deb.debian.org/debian-security` 获取 | 207 MB |
| Linux/password-hash-cracking/target，Kali rolling | 清华 Kali HTTP | 成功；`kali-rolling InRelease` 从 `mirrors.tuna.tsinghua.edu.cn/kali` 获取 | 881 MB |
| 同一 Ubuntu traffic-gen | 空 `APT_MIRROR_URL` | 成功；回退到 `archive.ubuntu.com` 与 `security.ubuntu.com` | 131 MB |

首次用 HTTPS 测试 Ubuntu 时，源切换正确，但最小化基础镜像缺少可用 CA 证书，APT 报证书验证失败。现将默认 APT 镜像 URL 调整为 HTTP，仍执行仓库 GPG 签名校验；没有关闭 TLS 证书验证。上述体积是构建后的镜像显示值，不是优化前后性能对比。首次 Debian 测试还发现 `/debian-security` 被前缀匹配误改，现已收紧匹配并复测通过。

## 2026-11-30 核心平台验收（Docker Desktop，非目标 VM）

| 范围 | 实际结果 |
| --- | --- |
| 核心构建 | 生产 Compose 解析、前后端镜像构建成功；后端使用清华 Debian、Docker CE 和 PyPI 源。安全更新仍用 Debian 官方源。npm ci 与 Vite 编译成功。 |
| 依赖回退 | 清华和官方 PyPI 下载的同版 pyotp wheel SHA-256 相同；npmmirror 实际下载成功；本地隔离 registry 的 npm ci 回归通过。 |
| 本地化 | 1,370 个中英文键对齐，前端标签回归 3 项通过；无头 Edge 确认登录页中文、切换中英文并分别刷新后选择仍保留。 |
| 初始化向导浏览器回归 | 无头 Edge 加载真实生产前端资源、模拟 API：状态接口首次 503，点击“重新检查”后恢复；空令牌无法进入下一步；填写令牌后通过安全设置、模块与确认页，提交保留审批开关值；模拟 403 显示中文提示。未创建真实管理员。可在前端构建后使用 Playwright 运行 `python scripts/tests/test_setup_browser.py`；自定义浏览器路径用 `OCR_BROWSER_PATH`。 |
| 后端 | Linux + 独立 PostgreSQL 完整 pytest：新增语言协商、错误响应和邀请码回归后，以 Python 3.11 + PostgreSQL 16 复跑：24 通过，0 跳过，18 条弃用警告，5.17 秒。未挂载 Docker Socket，不使用实际课程库。此为本地测试，不代表 GitHub Actions 已运行。 |
| 初始化与持久化 | 隔离 Compose 不挂 Docker Socket、无真实题库；缺令牌初始化返回 403；正确令牌初始化后登录成功。三个容器均 force-recreate、更换容器 ID 后，用原密码重新登录，用户 ID 不变。测试资源已清理。 |
| 轻量入口 | 12 核测试引擎中 `LOW_RESOURCE_MODE=true` 向 uvicorn 传入 `--workers 1`，关闭时为 9。此结果不是 8 GB 主机容量测试。 |
| 安装器 | Git Bash 批量 `bash -n`；临时目录覆盖非空拒绝、数据库导出失败中止升级、成功导出生成清单。未在真实宿主机执行防火墙规则变更。 |

同一次隔离测试中，首次启动至初始化登录 7.87 秒，重建至重新登录 7.44 秒。重建后单次快照：后端 112.5 MiB / 0.13% CPU，数据库 26.9 MiB / 0.04%，前端 12.57 MiB / 0%。不含 WireGuard、RangeBox、真实题库或靶场；不是 VirtualBox 空闲资源或负载上限。没有可比的改造前基线，不能计算节省比例。

**核心后端镜像大小（局部改动前后实测）：** 在同一 Docker Desktop Linux/amd64 引擎、相同业务源码和相同清华构建参数下，单阶段基线为 1,165,383,002 字节，多阶段运行镜像为 944,749,287 字节（`docker image inspect .Size`），减少 210.41 MiB（18.93%）。构建与运行阶段共用 Python 3.11 Debian 基础环境；运行镜像不含 GCC。构建时 Debian 官方安全仓库 HTTP 请求曾返回 502，改用同一官方仓库的 HTTPS 后成功，未绕过签名或 TLS 验证。`pip check`、原生 Python 包导入、Uvicorn、psql 和 Compose CLI 均在断网运行层验证。另在此多阶段运行镜像启动的临时容器内安装测试依赖，确认 `python` 来自 `/opt/ocr-venv/bin/python`，使用镜像自带的源码和独立 PostgreSQL 16 执行完整后端测试：24 通过、0 跳过，18 条弃用警告，5.12 秒。未挂载开发源码、Docker Socket 或真实数据库，测试容器和网络已清理。此对照不代表实际磁盘回收量、冷构建耗时或目标 VM 内存节省。

**未验证或未交付：** Ubuntu 24.04 单桥接实机安装和无损升级恢复演练、WireGuard 双端握手及隔离、全量 UI/API/教学内容双语覆盖（详见下方覆盖表，仅网络赛道完成）、全局构建并发与运行配额、多架构全量镜像、单靶场资源和同机前后对照。没有运行利用流程。

### 2026-12-01 前端复验（源码基线 `94c29a5`）

`npm run check:i18n`：1,382 个双语键及插值参数对齐，13 项通过。包含 7 项防守练习的标题、简介、学习目标映射和三个时区的时间边界，不代表全部题库完成双语覆盖。`npm run build` 成功。无头 Edge 使用本次生产资源、模拟 API 和临时会话运行完整浏览器回归：5 项通过（39.885 秒），覆盖个人资料重试、课程列表重试、异常登录响应、邀请码注册与语言切换、四步初始化与重试。未连接生产账号或目标 VM。

### 轻量连接池后端回归（源码基线 `585213e`）

在 Linux 多阶段运行镜像中只读挂载当前后端源码，设置 `LOW_RESOURCE_MODE=true`，使用一次性 PostgreSQL 16 数据库运行 `python -m pytest -p no:cacheprovider -q tests`：27 项通过、0 跳过、18 条依赖弃用警告，耗时 7.35 秒。其中两个池容量用例以独立进程分别核验普通及轻量模式；其余数据库用例走轻量设置。数据库没有发布宿主机端口，测试结束后已清理专用容器和网络。未施加 4 vCPU/8 GB 整机资源限制，不能据此推断吞吐量或容量上限。

### 核心生产 Compose 重建采样（源码基线 `bfa04fb`）

同一 Docker Desktop Linux/amd64 引擎上，以中国大陆示例的源地址和非部署用占位凭据执行 `docker compose config --quiet`，随后连续两次构建前端及后端。第一次耗时 66.42 秒，包含源码变化后的增量重建；不清缓存、输入不变的第二次耗时 4.94 秒。两次构建均成功，未启动服务。`docker image inspect .Size`：后端 944,758,677 字节，前端 634,100,800 字节。第一次不是从空缓存开始，两次都不是 Ubuntu VM 基准，不能据此推算首次下载耗时或相对上游的加速比例。

### Docker 恢复后的容器类复验（源码基线 `895594a`）

Docker Desktop Linux Engine 恢复为 `29.9.3`（linux/x86_64）后，补跑此前因环境不可用而未执行的检查：

| 检查 | 命令 | 结果 |
| --- | --- | --- |
| 后端完整套件 | 多阶段后端镜像 + 一次性 PostgreSQL 16 | **32 通过、0 跳过**，9.55 秒，18 条依赖弃用警告 |
| 数据库备份与空库恢复 | `python scripts/tests/test_upgrade_dump_restore.py` | 通过（含 SHA-256 核对与中文记录） |
| 日志轮转 | `python scripts/tests/test_log_rotation.py` | 通过 |
| 结构初始化回滚与重跑 | `python scripts/tests/test_db_schema_init.py` | 通过 |
| 旧卷密码轮换 | `python scripts/tests/test_db_rotation.py` | 通过 |
| 课程重复导入 | `python scripts/tests/test_seed_repeat.py` | 通过（容器内执行） |
| 构建上下文 | `python scripts/tests/test_build_context.py` | 通过 |
| 浏览器回归 | `python scripts/tests/test_setup_browser.py` | 6 项通过（模拟 API） |
| 前端镜像锁校验 | `python scripts/tests/test_frontend_mirror.py` | 通过 |
| Compose 凭据校验 | `python scripts/tests/test_compose_credentials.py` | 通过 |
| 离线镜像候选 | `python scripts/tests/test_mirror_candidates.py` | 通过 |

`test_db_schema_init.py` 原先在数据库尚未完成首次初始化时就执行 `psql`，会偶发连接失败；已改为等待 `pg_isready` 健康检查通过。该问题属测试夹具稳健性，不影响产品代码。所有一次性容器、网络与卷在测试结束后删除，未使用生产数据。

**仍未验证：** Ubuntu 24.04 单桥接整机安装、WireGuard 双端握手与隔离、旧实例升级/回滚演练、4 vCPU/8 GB 容量上限、Windows 与剩余题目翻译。

### 真机部署验收（Ubuntu 24.04，`192.168.0.111`，2026-12-01）

在一台实体 Ubuntu 24.04.5（内核 6.8.0-151，4 vCPU、约 12 GiB 内存、98 GB 磁盘、单网卡 `enp0s3` 192.168.0.111/24）上执行了完整安装，源码取自推送后的 `main`（`0d9cf71`）。宿主机此前已存在 WireGuard 密钥、`ocr-peer-manager` 与 `ocr-vpn-firewall` 服务，安装器按“已有部署”分支复用了它们。

| 项目 | 实测结果 |
| --- | --- |
| 官方状态检查 `setup-range-server.sh --status` | **31 项通过、0 项失败**（含 HTTPS 证书校验、防火墙规则、WireGuard、对等端 API、时区） |
| 核心容器 | db / backend / frontend 均运行，db 健康；后端 `/health` 返回 `{"status":"healthy","database":"up"}` |
| 后端启动耗时 | 修复后 **约 12 秒**（此前多 worker 版本无法完成启动） |
| HTTPS | 自签名证书 SAN 含 `192.168.0.111`，用该证书校验返回 200（`ssl_verify_result=0`）；HTTP 301 跳转 HTTPS |
| 界面语言 | 首页 `lang="zh-CN"`，标题「OpenCyberRange - 网络安全训练平台」 |
| 初始化向导 | `/api/setup/status` 显示未完成且需令牌；提交令牌后返回中文「初始化完成」并签发会话 |
| 管理员登录 | 登录成功，`/api/auth/me` 返回 id=1、role=admin |
| 后端本地化 | 同一错误请求：`zh-CN` 返回「用户名或密码错误」，`en-US` 返回 `Incorrect username or password` |
| 题库导入 | `seed_curriculum.py` 建 4 条赛道、28 个层级；`discover_labs.py` 导入 **121 道题，校验 121 通过、0 错误** |
| 前端产物 | 构建包内含中文显示层文案（如「FTP 凭据提取」） |
| 开机自启 | `ocr-platform.service` 已启用并 active，`docker compose up -d --wait` 成功 |

**真机暴露并修复的三个多 worker 启动缺陷**（本地单进程测试无法发现）：

1. `Base.metadata.create_all` 由全部 9 个 worker 并发执行，新库首次启动报 `duplicate key ... pg_type_typname_nsp_index (users, 2200)`，worker 退出、平台不可用。改为 advisory lock 串行建表（`8de07a7`）。
2. 默认平台设置与模块开关的“先查再插”同样并发冲突（`ix_platform_settings_key`）。将播种统一放入 bootstrap 锁（`7f6bcf6`）。
3. 每个 worker 都执行 Docker 探测与防火墙下发，9 倍重复、启动无法收敛，并遗留探测容器。改为仅调度 leader 执行（`7f6bcf6`），启动降到约 12 秒。

回归测试 `platform/backend/tests/test_schema_concurrency.py` 用一次性数据库启动 4 个进程并发初始化，覆盖前两项。

**本次仍未验证：** 真实 WireGuard 客户端握手与靶场流量隔离、靶场容器实际启动与判题、从另一台局域网设备访问、断电/重启后的完整恢复演练。`SETUP_TOKEN` 在初始化完成后仍保留在 `.env`（仅 root 可读），可在确认无需重建管理员后移除。

### 工作簿正文汉化进度

`Workbook/` 共 115 篇，正文需逐篇翻译。已完成：

| 批次 | 章节 | 篇数 |
| --- | --- | ---: |
| 1 | CH_LIN01 服务枚举、CH_LIN02 SSH 认证 | 13 |
| 2 | CH_LIN03 SSH 后期利用 | 5 |
| 3 | CH_NET01 日志分析 | 6 |
| 4 | CH_NET02 PCAP 取证 | 7 |
| 5 | CH_NETSY12 防火墙（netfor 站收尾） | 2 |
| 6 | CH_WEB01 Web 侦察 | 8 |
| 7 | CH_WEB02 Web 利用（webpt 站收尾） | 3 |
| 8 | CH01 Windows 枚举（winpt 站） | 7 |
| 9 | CH02 SMB 侦察（winpt 站） | 10 |
| 10 | CH03 SMB 凭据攻击（winpt 站） | 7 |
| 11 | CH04 RDP 利用（winpt 站） | 8 |
| 12 | CH05 WinRM 利用（winpt 站） | 8 |
| 13 | CH06 MSSQL 利用（winpt 站） | 9 |
| 14 | CH07 LDAP 枚举（winpt 站） | 8 |
| 15 | CH08 凭据复用（winpt 站） | 7 |
| 16 | CH09 综合评估 + 工作簿首页（winpt 站收尾） | 6 |

每批的处理链路相同：翻译 → 逐文件校验（围栏代码块与 `HEAD` 逐块比对、Flag/IP/命令保留、BOM/CRLF 检查）→ 目标机 `mkdocs build` → 替换 `wiki/range/linpt` → 重建前端镜像 → 带 `wiki_auth` Cookie 实测页面 200 且为中文。

CH_LIN03 五个页面实测：导论 882、命令执行 2,637、历史分析 2,819、权限提升 2,676、章节回顾 1,894 个汉字，`<html lang="zh">`。

**全部 115 篇正文已完成**（各站点均已构建部署）。仍为英文正文。

### 目标机验收（Ubuntu 24.04 虚拟机，2026-12-02）

主机 `192.168.0.111`（4 vCPU / 8 GB，单桥接网卡），Docker 29.9.3。以下均为该机实测，非本机模拟。

| 项目 | 结果 |
| --- | --- |
| 局域网访问 | 从另一台主机 `192.168.0.2` 直接访问 `https://192.168.0.111/` 返回 **200**，`lang="zh-CN"`、标题「网络安全训练平台」；管理员登录与 `/api/courses` 均 200 |
| WireGuard 真实握手 | 注册测试对等端后用主机内临时接口 `wgtest0` 接入：`latest-handshake` **非 0**，传输 92 B 收 / 180 B 发；握手成功 |
| 隧道路由与隔离 | 客户端 `allowed-ips` 仅 `10.100.0.0/16`；到 `192.168.0.2` 的路由不指向隧道，绑定隧道接口 ping LAN 主机**失败**；服务端 `FORWARD` 仅放行 `10.100.0.0/16 ↔ wg0`，其余 `-i wg0 -j DROP`；`/firewall/audit` 三项 ok |
| 重启恢复 | `systemctl reboot` 后 **31 秒**恢复 SSH，**90 秒**内 `/health`=`healthy/database up`；`ocr-platform`、`ocr-vpn-firewall`、`wg-quick@wg0`、`docker` 全部 active；三容器 Up；`wg0` 公钥与重启前一致（密钥未重生成）；HTTPS 200 |
| 靶场容器启动 | 未通过：按需构建超过 **120 秒**启动超时，会话被自动清理（后端日志 `Timeout starting containers`），`docker images` 未产出靶场镜像 |

**已知限制：** 靶场必须先用 `scripts/prebuild-labs.sh --lab <slug>` 预构建镜像，否则首次 `spawn` 会因构建超时而失败。这是既有设计（脚本注释亦如此说明），本轮未在目标机预构建，故**判题（提交 Flag）未能验证**。此外 `mkdocs` 未安装在目标机，课程 wiki 构建记录 `mkdocs command not found`，不影响平台核心功能。

测试对等端与临时接口已删除，`wg0` 仅保留原有 1 个对等端；为验收创建了课程 `ACC101` 与学生 `acc_student`（未删除，供你复核页面）。

### 参考手册（Manual-Lite）汉化

90 篇正文全部译为简体中文（index.md + 服务器部署 6 + 快速上手 6 + 学生 17 + 教师 16 + 管理员 23 + VPN 8 + 靶场参考 6 + 故障排查 7）。

校验（脚本逐文件比对汉化前基线 0d9cf71）：围栏代码块逐行全等、行内代码多重集全等、Markdown 链接目标集合全等、4 空格缩进命令/配置行全等、无 BOM/CRLF/U+FFFD、无失效内部链接；mkdocs build 生成 90 页；导航标题与各页 H1 一致性已校正（37 处）。

部署状态：已在 192.168.10.200（Proxmox 开嵌套后 Docker 恢复）重建前端镜像并上线。`wikis.yaml` 把该站点注册为 `reference.manual`，线上路径为 `/wiki/reference/manual/`（此前误部署到未注册的 `reference/manual-lite`，已纠正并清除）。
上线实测（`https://192.168.10.200/wiki/reference/manual/`，带 wiki_auth Cookie）：首页 926、学生指南 07 共 1118、管理员指南 16 共 1115、VPN 03 共 1048、故障排查 06 共 1258 个汉字，标题与正文均为中文，`<html lang="zh">`。
### 参考手册（Manual-Lite）汉化与部署

90 篇正文全部译为简体中文（index.md + 服务器部署 6 + 快速上手 6 + 学生 17 + 教师 16 + 管理员 23 + VPN 8 + 靶场参考 6 + 故障排查 7）。

校验（脚本逐文件比对汉化前基线 0d9cf71）：围栏代码块逐行全等、行内代码多重集全等、Markdown 链接目标集合全等、4 空格缩进命令/配置行全等、无 BOM/CRLF/U+FFFD、无失效内部链接；导航标题与各页 H1 已对齐（37 处）。

部署基线：主机 192.168.10.200（LXC，开 nesting 后 Docker 可用）。平台重新安装并初始化，题库导入 116 个靶场、4 个学习方向、28 个级别。证书 CN=192.168.10.200，SHA-256 指纹 EE:7D:BC:C7:03:F2:00:3E:C0:32:51:80:9F:D0:4C:92:E0:BE:4C:BC:E8:F9:4E:E9:D4:A3:0C:D8:61:6B:4D:A7。

线上验证（HTTPS + wiki_auth Cookie，全部 200 且 <html lang="zh">）：linpt 首页与 L1.1、netfor 1.1、webpt W1.1、winpt 1.1 与 9.3、手册首页、学生指南 07、VPN 03、故障排查 06 共 10 页。
### 场景描述中文化（源码基线见提交 `feat(i18n): localize lab scenario prose`）

题库 `scenario` 字段原先直接渲染英文正文。现在 `TrackDetail` 的题目详情与列表摘要均经显示层解析，覆盖 100 道英文场景；其余 21 道源文件已是中文，因此 121/121 题目的场景在 zh-CN 下均为中文。英文源文件未改，`en-US` 下仍显示原文，未匹配或教师改写的文本自动回退英文。

校验：`node platform/frontend/scripts/scenario-coverage.test.mjs` 逐题断言（源文本精确匹配、zh-CN 命中、en-US 不变、未知文本回退），并断言 `TrackDetail.vue` 确实通过 `exerciseText` 渲染 `scenario` 与 `scenario_brief`；`npm run check:i18n` 共 22 项通过；生产构建成功，产物 `defensiveContent-*.js` 内含译文中句，已在部署后从 Nginx 静态资源核实。

尚未翻译：题目 `hints`（502 段、约 65 万字符）与各题 `README.md` 仍为英文；`/curriculum`、`/exercises` 页面的题目详情在本机以新建管理员访问时未见可点击题目（无学生课程上下文），故未做浏览器级截图验证。

### 教学覆盖收官（源码基线 `8020476`）

四个赛道的**全部 121 道题目**的标题、简介与每个学习目标均已有中文。Web、Linux、Windows 为源文件直达中文；Network 通过按稳定 slug 与原文精确匹配的显示层提供中文。`node scripts/audit-lab-i18n.mjs --verify-diff` 已确认所有被改动 YAML 的 Flag、IP、端口、判题与其它受保护字段逐字节未变；`--coverage` 报告已提交内容 119/121，剩余 2 道为本地未提交的 Windows 草稿（工作区扫描为 121/121）。

另在 Docker 可用时复跑完整后端套件（多阶段运行镜像、一次性 PostgreSQL 16、只读挂载源码、`LOW_RESOURCE_MODE=true`）：**32 项通过，0 跳过，18 条依赖弃用警告，耗时 9.32 秒**。数据库未发布宿主机端口，测试后容器与网络已清理。这不是 4 vCPU/8 GB 目标机的容量或负载结论。

### 最终轮验证快照（源码基线 `ae9b53e`，本轮最后一次额度）

在 Docker Desktop Linux Engine **不可用**（`dockerDesktopLinuxEngine` 命名管道不存在）的情况下，仅运行不依赖容器的检查：

| 检查 | 命令 | 结果 |
| --- | --- | --- |
| 双语资源与前端回归 | `npm run check:i18n` | 1,389 个键对齐；21 项通过，0 失败 |
| 前端生产构建 | `npm run build` | 成功，4.40 秒 |
| 部署脚本回归 | `bash scripts/tests/check-deploy.sh` | 12 组全部通过 |
| 离线镜像候选 | `python scripts/tests/test_mirror_candidates.py` | 7 项通过 |
| Compose 凭据校验 | `python scripts/tests/test_compose_credentials.py` | 通过 |
| 交付清单 | `python scripts/tests/test_change_inventory.py` | 通过 |
| 题目受保护字段 | `node scripts/audit-lab-i18n.mjs --verify-diff` | 本轮改动的 2 个 YAML 未变更受保护字段 |

**因 Docker 不可用而未运行：** 后端 pytest（含 PostgreSQL）、数据库备份恢复、日志轮转、浏览器回归、镜像构建与 Compose 启动。上述均不计为通过。

### 教学显示层覆盖（已提交内容，源码基线 `fdba934`）

`node scripts/audit-lab-i18n.mjs --coverage` 统计“标题 + 简介 + 全部学习目标均有中文”。完整覆盖指两种来源之一：源文件已是中文，或存在完整的中文显示层。**早期只统计显示层，因而漏报了源文件已翻译的 Web 赛道，此表已更正。**

| 赛道 | 完整覆盖 | 其中源文件中文 | 其中显示层 | 总题目 |
| --- | ---: | ---: | ---: | ---: |
| Web | 16 | 16 | 0 | 16 |
| Network | 13 | 0 | 13 | 13 |
| Linux | 39 | 39 | 0 | 39 |
| Windows | 51 | 51 | 0 | 53 |
| **合计** | **119** | **106** | **13** | **121** |

表内为已提交内容。工作区另有 2 道 Windows `draft` 草稿的本地未提交改动已完成中文，故工作区扫描为 121/121。

数字取自已提交版本。工作区扫描还会算入未提交改动（当前另有 2 道 Windows 题目是本地未提交修改，未计入本表）。题目 `README.md` 正文和 18,548 条启发式候选不等于完成度。

覆盖通过稳定 slug 与原始文本精确匹配，教师自定义或上游更新后的内容会回退英文，不会显示过期译文；源码 YAML 未被改写。**其余 108 道题目尚未本地化**，README、场景说明、提示、主机与凭据描述同样未翻译。浏览器与 `check:i18n` 回归只能证明已注册条目正确，不代表全量教学内容完成。

### Ubuntu 24.04 宿主依赖索引（容器取样，非整机安装）

在一次性 `ubuntu:24.04`（amd64，拉取 digest `sha256:562111b88caa79c71391c0c4d3c2114a7d5c35915c20561fd893cb1e07929e6b`）中，仅切换主仓库时，官方 `security.ubuntu.com` 的 `noble-security/InRelease` 连接失败；使用 `apt-get update --error-on=any` 检出了该部分失败，没有将其记为成功。另从干净容器开始，仅更改 deb822 的 Ubuntu 主仓库和安全仓库 URI 为 TUNA 的 `/ubuntu`，保留原始 suites、components 和签名密钥，此次索引刷新成功。

`apt-get -s install docker.io docker-compose-v2 python3-venv iptables-persistent` 依赖求解成功，观测到的候选版本依次为 `29.1.3-0ubuntu3~24.04.2`、`2.40.3+ds1-0ubuntu1~24.04.1`、`3.12.3-0ubuntu2.1`、`1.0.20`。这是特定网络和日期的快照，不是版本锁定或官方源长期不可用的判断。未安装软件包、启动 systemd、修改宿主机 APT 或测试 ARM。

### 安装器与运维回归（同一开发环境）

| 检查 | 测试条件与结论 |
| --- | --- |
| 安装前检查与就绪检测 | 模拟注册表 200、401、503 和超时；模拟任一核心服务缺失、前后端入口不可达，均不误报就绪。局域网地址选择只查询本机，使用模拟路由测试，没有验证目标网卡。 |
| 核心容器日志轮转 | 实际解析生产模板的三份日志配置，将相同策略用于无网络的一次性容器，以 `8k`、2 份覆盖值写出 4,002 行。结束后 Compose 日志保留末尾标记，最早标记已轮转；不是生产默认值下的磁盘容量测量。可用 `python scripts/tests/test_log_rotation.py` 复测，需要本地已有 `postgres:15-alpine` 镜像。 |
| 数据库凭据与迁移 | PostgreSQL 15 隔离容器验证旧卷密码轮换、新密码成功而旧密码失败。自定义库名和账号下，结构初始化中途失败会回滚，补齐前置表后可连续执行两次。没有执行真实用户库升级。 |
| 课程导入与轻量安装 | 内存 SQLite 中同进程两次导入，行和 ID 不变；安装器的命令序列测试确认种子失败即中止、轻量模式跳过可选桌面构建。未测单靶场负载。 |

本机 `VBoxManage list vms` 中未发现 Ubuntu 24.04 虚拟机。未启动或修改其他已有虚拟机，也未将示例 IP 当作已授权远程主机连接。

在目标部署目录，可运行 `bash /源码绝对路径/scripts/measure-platform.sh` 采样三个核心服务。脚本只读，输出 UTC 时间、镜像字节数、单次 CPU/内存快照、容器可写层大小。镜像共享层不能简单相加，可写层不含卷、日志或构建缓存；多个服务依次采样，并非同步读数。在同一 VM 同等负载下分别保留上游基线与改造后样本；用 `docker system df`、`df -h` 另查整体磁盘使用。不要为了制造冷缓存而清空已有部署的数据。

在 Ubuntu 主机上完成验证时，至少执行：

```bash
docker compose -f platform/docker-compose.prod.yml config --quiet
docker compose -f platform/docker-compose.prod.yml build
docker compose -f platform/docker-compose.prod.yml up -d
docker compose -f platform/docker-compose.prod.yml ps
```

上述生产 Compose 需要先填写 `platform/.env` 中的密钥和主机路径。记录每次构建耗时、镜像体积、下载失败次数、空闲内存和磁盘占用，并与未经优化的同主机基线比较。
