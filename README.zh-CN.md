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

安装器仍会交互询问本地网络或公网部署、WireGuard 参数、靶场发现和预构建。局域网模式请选择本地网络。默认不预构建全部靶场。完成后访问 `https://<服务器 IP>`，按页面初始化管理员、下载 WireGuard 配置并启动练习。

当前中文界面和教学内容尚未全部翻译；本分支主要完成镜像配置链路。不要把此分支视作已经通过 Ubuntu 实机验收的发布版本。

## 文档

- [安装和初始化](docs/zh-CN/installation.md) · [运行配置](docs/zh-CN/configuration.md) · [WireGuard](docs/zh-CN/wireguard.md)
- [排错](docs/zh-CN/troubleshooting.md) · [升级与恢复](docs/zh-CN/upgrade.md) · [开发与上游同步](docs/zh-CN/development.md)
- [镜像源和官方回退](docs/zh-CN/mirror-configuration.md)
- [低资源环境建议](docs/zh-CN/low-resource-mode.md)
- [测试与未验证项目](docs/zh-CN/verification.md)
- [本地化进度与检查](docs/zh-CN/localization.md)

安全边界沿用上游设计：数据库和后端 API 不直接对局域网开放，WireGuard 和靶场网络隔离不得关闭。Docker Socket 只挂载给后端，部署主机应限制管理权限。
