# 平台前端开发与验证

在独立的源码工作区开发，不要直接修改安装目录内的构建副本。前端为 Vue + Vite；与项目镜像一致，使用 Node.js 22 和 npm。在仓库根目录执行：

```bash
cd platform/frontend || exit 1
npm ci
npm run check:i18n
npm run lint
npm run build
```

- `npm ci` 使用锁文件安装，适用于干净的开发工作区。不要删除锁文件来绕开下载问题。
- `check:i18n` 检查中英文键是否对齐、静态引用的键是否存在，并运行平台标签回归测试。新增用户可见文字应同时维护两种语言；过滤值、接口字段和数据库标识保持稳定，不要把翻译后的显示文字发给后端。
- `lint` 检查源码，`build` 生成 `dist/` 静态产物。构建成功不代表身份认证或服务器部署已通过验证。
- 本机预览页面可用 `npm run dev -- --host 127.0.0.1`（默认端口 5173）。Vite 的 `/api` 代理目标是 `http://backend:8000`，这个服务名通常只在 Compose 网络内可解析；独立前端预览并非完整平台。不要连接生产数据库或向公网发布开发服务器。

## 部署脚本回归

在仓库根目录运行 `bash scripts/tests/check-deploy.sh`。它按明确的测试清单执行 12 组离线检查，覆盖镜像模式、地址选择、密钥格式、安装保护、宿主依赖与健康状态、TLS 中断恢复、防火墙规则持久化失败、更新预览、备份和更新来源等。需要 Bash、Git、OpenSSL 和可执行的 `python3`（Python 3.8+）；不需要 root，不会对宿主机执行真实安装。若本机有 Docker Compose CLI，可加 `--compose`，以真实 Compose 解析器检查旧配置迁移，共 13 组。部分用例故意触发错误；以最终退出码为准，任何一组失败都会立即停止。

需要容器的数据库类测试（`scripts/tests/test_db_schema_init.py`、`test_upgrade_dump_restore.py`、`test_log_rotation.py`、`test_db_rotation.py`）会新建一次性 Compose 项目，用 `pg_isready` 健康检查等待数据库真正就绪后再执行 `psql`，结束后删除容器与网络。**Windows 上必须设置 `TEST_BASH` 指向 Git Bash**（例如 `C:\Program Files\Git\bin\bash.exe`），否则测试会调用 WSL `bash` 而失败；这属于测试环境差异，不是产品缺陷。

GitHub Actions 的 [Platform localization and deployment checks](../../.github/workflows/platform-checks.yml) 在涉及前端或部署脚本的拉取请求上运行，也支持手动触发。任务使用 Ubuntu 24.04、Node.js 22 和只读仓库权限，检查安装脚本、独立 npm registry、双语资源及前端生产构建，并用仅测试环境安装的 Playwright/Chromium 运行生产页面回归。浏览器请求由本地测试夹具接管，不连接线上平台。后端测试单独使用 Python 3.11 和临时 PostgreSQL 16；不使用部署密钥，不启动靶场，也不发布镜像。CI 通过不等价于目标虚拟机验收。

## 交付清单与上游同步

从仓库根目录运行 `python3 scripts/export-change-inventory.py --base 597bc41 --head HEAD > change-inventory.json`，导出本地初始公开版以来的已提交文件清单和提交记录。清单含基线、共同祖先和目标的完整提交哈希；在另一份保留历史的工作区可用相同哈希复核。重命名按删除和新增列出。它不读取未提交文件内容，也不是测试报告或源码归档。

同步上游时先确认 `git status` 和 `git remote -v`。保留自己的 `origin`；如尚无上游远端，可执行 `git remote add upstream https://github.com/syntaxoverride/opencyberrange.git`。`git fetch upstream` 后用 `git remote show upstream` 核实默认分支，在独立集成分支审阅并合并差异；不要覆盖本地未提交内容、强推或自动发布。重点复核迁移、Compose 生成逻辑和双语资源。

改动后分别切换中英文，复查普通用户和管理员页面的表单标签、错误提示及键盘操作。进一步约定见[本地化说明](localization.md)和[验证说明](verification.md)。
