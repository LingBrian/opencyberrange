# 仓库结构与改动核对表

基线 `a2c8fc7`。以下按 Git 已跟踪文件计数，不计运行目录、缓存、未提交内容或构建产物。它是源码导航，不是镜像通过率。

| 范围 | 入口及依赖 | 修改时同时核对 |
| --- | --- | --- |
| 用户界面 | [Vue/Vite 前端](../../platform/frontend/)有 17 个顶层视图，生产阶段由 Nginx 提供静态资源并代理 API | 两个语言目录、API 客户端语言头、表单状态、浏览器刷新和访问权限。仅编译成功不能证明接口可用。 |
| 服务与数据库 | [FastAPI 后端](../../platform/backend/)有 14 个顶层路由模块；SQLAlchemy 连接 PostgreSQL。[数据库入口](../../platform/db/)与[初始化脚本](../../platform/scripts/init_database.sh)分别负责凭据同步与结构初始化 | JSON/HTTP 契约、数据卷、会话密钥、迁移事务和隔离数据库测试。不要用空库测试代替旧库恢复。 |
| 部署与运维 | [服务器入口](../../scripts/setup-range-server.sh)委托[平台安装器](../../scripts/install-platform.sh)生成运行配置；[升级脚本](../../scripts/deploy-updates.sh)操作运行目录。`scripts/` 顶层共 15 个 Shell 脚本 | 安装器生成的 Compose 与[手动生产模板](../../platform/docker-compose.prod.yml)是不同入口；环境参数、回环端口绑定、日志轮转与就绪检查需分别验证。 |
| 网络与镜像源 | 宿主机负责 WireGuard、对等端管理及防火墙；[共享源配置](../../scripts/mirror-config.sh)解析地区与覆盖值。Compose 构建参数不自动传给后端发起的构建 | 检查[后端容器服务](../../platform/backend/app/services/docker_manager.py)及独立构建上下文；桌面字体与无界面服务依赖分开处理。不得用关闭签名、TLS 或隔离来规避失败。 |
| 教学与桌面 | [题库](../../platform/labs/)有 121 个 `lab.yaml`；另有 [Workbook](../../Workbook/)、[桌面镜像](../../RangeBox/)、[Ubuntu 桌面](../../UbuntuBox/)及[模板](../../platform/templates/) | 学员看到的名称、简介和目标可在展示层翻译；不要翻译标识、参数、判题数据。范围和遗漏用前端的 `audit:labs` 查看，不能将启发式候选数当作翻译百分比。 |
| 验收与 CI | [GitHub Actions](../../.github/workflows/platform-checks.yml)、[测试说明](verification.md)、[开发指南](development.md) | 区分真实容器、模拟 API、浏览器、托管 CI 和目标虚拟机证据。 |

**构建入口盘点：** 文件名以 `Dockerfile` 开头的已跟踪文件 171 个，其中题库内 160 个（Linux 59、Windows 59、Web 24、Network 17、共享 1）；其余 11 个分布于平台、桌面、模板及测试工具。文件名含 `compose` 且扩展名为 `.yml` 或 `.yaml` 的文件共 124 个。一个题目可有多个容器；这些计数既不是 171 个不同基础系统，也不表示 171 个构建已逐一实测。

交付时用[清单导出工具](../../scripts/export-change-inventory.py)按提交哈希生成实际改动文件及提交记录。不要根据此结构表批量替换全部 Dockerfile 或升级教学依赖。
