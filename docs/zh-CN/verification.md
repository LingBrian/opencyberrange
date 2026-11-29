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

以下项目**未验证**：`docker compose config --quiet`、完整平台镜像构建、`docker compose up -d`、PyPI/npm 镜像站实际下载、前后端测试、中文界面、WireGuard 连接、Flag 自动判题、重启与持久化、性能基线及优化后数据。代表性靶场构建成功不等于整个平台可正常部署。

在 Ubuntu 主机上完成验证时，至少执行：

```bash
docker compose -f platform/docker-compose.prod.yml config --quiet
docker compose -f platform/docker-compose.prod.yml build
docker compose -f platform/docker-compose.prod.yml up -d
docker compose -f platform/docker-compose.prod.yml ps
```

上述生产 Compose 需要先填写 `platform/.env` 中的密钥和主机路径。记录每次构建耗时、镜像体积、下载失败次数、空闲内存和磁盘占用，并与未经优化的同主机基线比较。
