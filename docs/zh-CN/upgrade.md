# 升级、备份与恢复边界

**已有平台使用 `--update`，不要使用 `--fresh`。** 安排维护窗口，记录当前源码版本、运行目录和服务状态，暂停用户写入。确认管理员有带外访问，并在独立位置保有最近测试过的加密备份；同机备份不能抵御磁盘丢失。

从源码仓库根目录执行，路径须与首次安装完全一致：

```bash
export OCR_PLATFORM_DIR=/opt/ocr-runtime
sudo docker compose --project-directory "$OCR_PLATFORM_DIR" ps
sudo env OCR_PLATFORM_DIR="$OCR_PLATFORM_DIR" bash scripts/setup-range-server.sh --update
```

1. 执行前核对当前运行目录包含原 `.env` 与 `docker-compose.yml`，原数据库可用，磁盘足以容纳代码副本、SQL 导出和镜像构建。确认 Git 上游受信；默认只运行 `git pull --ff-only`。网络错误、未配置跟踪分支或历史分叉导致拉取失败时将停止部署，不自动合并或改用旧代码。离线时先自行核对本地提交和未提交的差异；确定使用这份源码后，在更新命令的 `sudo env` 后加 `OCR_UPDATE_SOURCE=local`。ZIP 安装须自行准备可信的新版本源码，保留旧版本。
2. 更新入口先调用平台安装器，在运行目录 `.backups/pre-upgrade-…/` 创建备份，复制现有配置、前后端目录等，并通过运行中的 `db` 服务执行 `pg_dump`。只有命令成功且导出非空时才将临时文件改名为 `database/labdb.sql` 并继续部署。**失败即停止；不要绕过检查直接部署或使用 `.partial` 恢复。**
3. 保存备份路径和版本，检查 SQL 文件及清单。复制备份后，在备份根目录执行 `sha256sum -c DATABASE_SHA256SUMS`；不匹配时不要导入。该检查可发现意外损坏，不是数字签名，不能证明来源可信。该备份**不是主机快照**：另外保护 `workbook_data` 卷、TLS 证书、宿主机 WireGuard 与对等端管理配置等状态。备份中的 `.env` 和用户数据应与生产凭据同级保护。
4. 更新后检查 `sudo docker compose --project-directory "$OCR_PLATFORM_DIR" ps`、后端 `/health`、页面登录、语言切换和现有用户数据。核对实际部署版本；仅看到脚本结束不足以证明升级成功。

**选择正确的备份目录。** 官方更新入口会先创建 `pre-upgrade-…`，随后子脚本还会创建 `deploy-…`。前者包含本次数据库导出、校验清单和运行文件；后者只保存运行文件，包括当时的 Compose 配置和数据库入口脚本。子脚本状态记录的 `backup_path` 指向后者；上层传入本次数据库备份且 SQL 与校验清单均存在时，另有 `database_backup_path` 指向前者。这个字段仅用于定位，不是完整性证明。恢复数据库时请使用外层安装器报告的 `pre-upgrade-…`，核对时间、运行目录和 `BACKUP_MANIFEST.txt`，不要仅凭目录修改时间选择“最新备份”。直接调用子脚本不会代替 `pg_dump`。

默认升级会复用前后端镜像的构建层；源码或依赖清单变化时 Docker 仍会重建受影响的层。排查旧缓存时，可在上述更新命令的 `sudo env` 后加 `OCR_REBUILD_NO_CACHE=true`，仅本次跳过构建层缓存。它不清除 BuildKit 的 pip/npm 下载缓存、不删除数据卷，也不等于强制拉取最新基础镜像。

若需回退，先停止新版本写入并保留现场；在隔离的恢复主机上使用升级前版本和匹配的配置，向**空的兼容数据库**试恢复完整 SQL，再恢复相应卷和密钥。验证登录、数据与 VPN 配置可读取后再切换流量。不要把旧 SQL 直接覆盖到仍在服务的数据库中。参见[故障排查](troubleshooting.md)。

开发机可运行 `python3 scripts/tests/test_upgrade_dump_restore.py` 验证备份路径：它新建专用 Compose 项目，使用真实安装器生成 SQL 导出，在另一空库中以单个事务导入，核对中文测试记录和主键。需要 Bash、Docker Compose 和 PostgreSQL 15 镜像。不会读取已有平台运行目录，不使用生产数据；该检查不能替代你自己的全量恢复演练。
