# 低资源部署

4 vCPU、8 GB、100 GB 的虚拟机应在安装时跳过“预构建全部靶场”，按需启动轻量练习。使用 `bash scripts/prebuild-labs.sh --lab <slug>` 单独构建，默认并发数为 1；需要时才构建 RangeBox。后端生产 Compose 使用一个 Uvicorn worker，靶场服务仍保留原有 CPU/内存上限与网络隔离。

在**全新安装**时传 `--low-resource`：安装器记录 `LOW_RESOURCE_MODE=true`，跳过全量预构建提示，也跳过 RangeBox 和 UbuntuBox 两个可选桌面镜像的构建。安装仍构建并启动平台核心服务，只启动一个后端 worker。新机器没有预存桌面镜像时，浏览器桌面不可用；这不影响平台登录，也不会关闭 WireGuard。不传此参数时生成的部署沿用按 CPU 数量计算 worker 的上游策略。手动生产 Compose 模板一直固定为单 worker。这个开关不是全局靶场配额，也不会变更既有部署的数据。

后端的 SQLAlchemy 连接池也读取 `LOW_RESOURCE_MODE`。轻量模式下每个 worker 最多保留 2 个池内连接，繁忙时另允许 2 个临时连接；普通模式维持 5 + 10。连接池按需打开连接，不是启动时预分配；达到上限后请求等待连接，仍使用原来的 30 秒等待超时。这不是数据库所有客户端的总连接上限，也不是吞吐量保证。

新生成的部署和手动生产模板为数据库、后端、前端分别启用 Docker `json-file` 日志轮转：每个容器默认每份 `10m`、最多 3 份。可在运行目录 `.env` 设置 `OCR_LOG_MAX_SIZE` 和 `OCR_LOG_MAX_FILES`。应用到已有容器需要更新 Compose 配置并重建容器，仅执行 `restart` 不生效。若原来使用集中日志驱动，应保留自己的 `logging` 覆盖。此配置不修改 Docker 守护进程，也不限制数据库卷、构建缓存或其他容器的磁盘用量。

磁盘余量可用 `docker system df` 检查。清理缓存前先确认没有正在进行的构建；`docker builder prune` 会删除未使用的构建缓存，后续构建会重新下载依赖。不要删除正在使用的镜像或数据卷。

目前尚未实现全局同时运行靶场数量上限，也未完成该硬件规格下的负载验收。需要多用户或重型 Windows/QEMU 靶场时，应使用更高资源配置。
