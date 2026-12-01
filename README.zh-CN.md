# OpenCyberRange 中文部署说明

OpenCyberRange 是基于 Docker 和 WireGuard 的自托管网络安全练习平台。原始项目、许可证与版权信息见 [英文 README](README.md)、[LICENSE](LICENSE) 和 [NOTICE](NOTICE)。本仓库的中国大陆镜像适配仍在开发中，首次部署前请阅读下面的验证范围。

## 建议环境

以 Ubuntu Server 24.04 LTS、4 vCPU、8 GB 内存、100 GB 磁盘、VirtualBox 单桥接网卡为例。`192.168.0.111` 只是示例，实际应使用与你的局域网相符的固定地址。4 vCPU/8 GB 低于完整靶场和桌面环境的舒适配置，先按需构建靶场，避免同时运行多个重型镜像。

## 安装

先为虚拟机配置桥接网卡和局域网固定 IP，并确认 DNS、网关和时间同步。将本分支的完整源码放到 Ubuntu 主机后执行：

```bash
cd opencyberrange
sudo env OCR_PLATFORM_DIR=/opt/ocr-runtime bash scripts/setup-range-server.sh \
  --install --mirror cn --low-resource --server-ip 192.168.0.111
```

上述命令仍是交互式安装。单桥接个人环境请选择局域网部署；`--server-ip` 不会替你设置网卡。`--low-resource` 跳过全量预构建和两个可选桌面镜像，核心后端使用一个 worker。完成后先核对服务状态及 HTTPS 证书，再从客户端访问 `https://<服务器 IP>/setup` 创建首位管理员。不要通过局域网明文 HTTP 提交初始化令牌。

## 当前可用范围

- **语言：** 平台默认简体中文，可切换英语。界面键名已全部对齐；**教学内容按赛道推进**：121 道题目的标题、简介和学习目标**均已具备中文**：Web 16、Network 13（中文显示层）、Linux 39、Windows 51 为源文件中文。另有 2 道 Windows `draft` 草稿在本地未提交工作中也已中文化。翻译按“原文精确匹配 + 稳定 slug”实现，源文件中的 Flag、IP、端口与判题配置一律不翻译、不改写。用 `node scripts/audit-lab-i18n.mjs --coverage` 查看实时覆盖；该命令同时统计“源文件已是中文”和“中文显示层”，不要以键名对齐代替内容翻译。
- **中国大陆构建：** 核心镜像已使用国内 APT、PyPI 和 npm 源实际构建；支持切回上游。换源工具默认只生成供审核的候选文件，不会覆盖宿主机配置。见[镜像指南](docs/zh-CN/mirror-configuration.md)。
- **验证：** Docker Desktop Linux/amd64 上，在多阶段运行镜像中只读挂载当前后端源码并连接独立 PostgreSQL 16，25 项测试全部通过。前端 20 项本地化回归通过，生产构建成功；无头 Edge 的 6 项浏览器测试通过，覆盖初始化、登录异常与存储失败、注册、课程和个人资料（模拟 API）。部署脚本的 13 组回归通过；其中包含模拟故障，不等同于 12 次实际部署。具体测量值见[验收记录](docs/zh-CN/verification.md)。
- **仍待目标机验收：** Ubuntu 24.04 VirtualBox 单桥接整机安装、真实 WireGuard 客户端握手及隔离、旧实例升级恢复、4 vCPU / 8 GB 条件下的容量上限。不要把此分支当作已通过这些验收的发布版本。

## 文档

- [安装和初始化](docs/zh-CN/installation.md) · [运行配置](docs/zh-CN/configuration.md) · [WireGuard](docs/zh-CN/wireguard.md)
- [排错](docs/zh-CN/troubleshooting.md) · [升级与恢复](docs/zh-CN/upgrade.md) · [开发与上游同步](docs/zh-CN/development.md)
- [仓库结构与构建入口盘点](docs/zh-CN/repository-map.md)
- [镜像源和官方回退](docs/zh-CN/mirror-configuration.md)
- [低资源环境建议](docs/zh-CN/low-resource-mode.md)
- [测试与未验证项目](docs/zh-CN/verification.md)
- [本地化进度与检查](docs/zh-CN/localization.md)

安全边界沿用上游设计：数据库和后端 API 不直接对局域网开放，WireGuard 和靶场网络隔离不得关闭。Docker Socket 只挂载给后端，部署主机应限制管理权限。
