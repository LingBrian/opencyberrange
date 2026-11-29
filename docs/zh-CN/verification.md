# 验证记录

当前开发环境为 Windows 工作区，Docker、Python 可执行文件因沙箱权限无法运行，也未连接 Linux 虚拟机。已执行 Git Bash `bash -n` 检查四个改动的 Shell 文件；运行 `node tools/inject-apt-mirror.mjs` 确认所有适用 Dockerfile 都有镜像钩子；执行 `git diff --check` 检查补丁格式。

以下项目**未验证**：`docker compose config --quiet`、核心镜像和代表性靶场构建、`docker compose up -d`、APT/PyPI/npm 镜像站实际下载、官方源回退、前后端测试、中文界面、WireGuard 连接、Flag 自动判题、重启与持久化、性能基线及优化后数据。不得据此声称可以正常部署或性能有所提升。

在 Ubuntu 主机上完成验证时，至少执行：

```bash
docker compose -f platform/docker-compose.prod.yml config --quiet
docker compose -f platform/docker-compose.prod.yml build
docker compose -f platform/docker-compose.prod.yml up -d
docker compose -f platform/docker-compose.prod.yml ps
```

上述生产 Compose 需要先填写 `platform/.env` 中的密钥和主机路径。记录每次构建耗时、镜像体积、下载失败次数、空闲内存和磁盘占用，并与未经优化的同主机基线比较。
