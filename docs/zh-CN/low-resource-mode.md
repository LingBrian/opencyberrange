# 低资源部署

4 vCPU、8 GB、100 GB 的虚拟机应在安装时跳过“预构建全部靶场”，按需启动轻量练习。使用 `bash scripts/prebuild-labs.sh --lab <slug>` 单独构建，默认并发数为 1；需要时才构建 RangeBox。后端生产 Compose 使用一个 Uvicorn worker，靶场服务仍保留原有 CPU/内存上限与网络隔离。

磁盘余量可用 `docker system df` 检查。清理缓存前先确认没有正在进行的构建；`docker builder prune` 会删除未使用的构建缓存，后续构建会重新下载依赖。不要删除正在使用的镜像或数据卷。

目前尚未实现全局同时运行靶场数量上限，也未完成该硬件规格下的负载验收。需要多用户或重型 Windows/QEMU 靶场时，应使用更高资源配置。
