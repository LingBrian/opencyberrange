# 在专用服务器上安装平台

以下命令从**源码仓库根目录**运行，使用带 systemd 的 Ubuntu/Debian 专用主机。安装器会安装软件包、启动 Docker 与 WireGuard、设置 IP 转发并修改防火墙；不要在承载其他业务的机器上试装。远程操作前保留控制台或其他带外管理通道。安装器不会为 SSH 新增全网放行规则：请自行确认现有管理来源和端口可达，保留原有访问限制；旧部署的 SSH 规则也不会自动删除。

## VirtualBox 单桥接网卡与固定地址

关闭虚拟机后，在 VirtualBox 的“网络 → 网卡 1”选择“桥接网卡”，绑定宿主机实际连接受信局域网的物理网卡，勾选“接入网线”。保持其他虚拟网卡关闭，避免默认路由选错。桥接不是 NAT：局域网设备可以直接访问虚拟机开放的服务，不要在公共 Wi-Fi 或生产办公网试装。

优先在路由器按虚拟机网卡 MAC 做 DHCP 地址保留。若必须在 Ubuntu Server 24.04 内设置静态地址，**在 VirtualBox 控制台而非仅通过 SSH** 操作。先用 `ip -br link`、`ip -4 addr`、`ip -4 route` 和 `resolvectl status` 记下网卡名、网关、DNS；确认地址不与 DHCP 池和已用地址冲突。执行 `sudo netplan get` 检查现有合并配置，并将 `/etc/netplan` 完整备份到该目录以外。若配置由 cloud-init 或其他工具维护，先确认其持久配置来源，不要新建另一份相互冲突的定义。

以下仅示范一张网卡的配置。请在原配置中调整对应网卡，保留无关项；`enp0s3`、`192.168.0.111/24` 和网关/DNS `192.168.0.1` 均需替换为本机实际值，路由器未提供 DNS 转发时应使用管理员指定的 DNS。

```yaml
network:
  version: 2
  ethernets:
    enp0s3:
      dhcp4: false
      addresses: [192.168.0.111/24]
      routes:
        - to: default
          via: 192.168.0.1
      nameservers:
        addresses: [192.168.0.1]
```

运行 `sudo netplan generate` 检查配置，再运行 `sudo netplan try --timeout 120`。在确认提示结束前，通过另一台局域网设备测试可达性，并在虚拟机核对默认路由和 DNS。确认无误才接受；失败时不要确认，回到控制台核对回滚结果，恢复备份配置后再试。安装参数 `--server-ip` **只设置平台使用的地址，不会替你修改网卡**。

## 安装与首次初始化

1. 将源码与运行目录分开，例如源码在 `/srv/src/OpenCyberRange`，运行目录选 `/opt/ocr-runtime`。全新安装的运行目录必须不存在或为空，各级路径均不能经过符号链接；如平时通过链接访问，请改用实际目录的绝对路径。请勿指定仓库、用户主目录或含隐藏文件的目录。先核对宿主机没有同名容器、旧数据卷或占用 Web 端口的服务。
2. 在受信网络执行下列命令。**以后每次运行管理或升级命令都传同一个绝对路径**，避免 sudo 环境或登录用户变化导致脚本选错部署。

   ```bash
   export OCR_PLATFORM_DIR=/opt/ocr-runtime
   sudo env OCR_PLATFORM_DIR="$OCR_PLATFORM_DIR" bash scripts/setup-range-server.sh --install
   ```

3. 根据客户端位置选择局域网或互联网模式。局域网多网卡时，可在安装命令末尾加 `--server-ip <局域网IPv4>`，以客户端实际可达的地址为准。镜像选择见[镜像配置](mirror-configuration.md)。公网部署先用上游访问控制限制访问，只在证书及权限验证完成后开放。
4. 在宿主机执行 `sudo docker compose --project-directory "$OCR_PLATFORM_DIR" ps`，确认 `db` 健康、`backend` 和 `frontend` 均在运行。用受信任的 HTTPS 地址访问 `/setup`，使用安装器在终端显示的初始化令牌建立首个管理员。无交互终端时由管理员在受保护的运行目录 `.env` 中读取 `SETUP_TOKEN`，切勿把它贴到工单。不要从不受信网络通过明文 HTTP 提交令牌或密码。

已有安装请使用[升级流程](upgrade.md)，而非强行清空目录。首次安装中断请先[诊断](troubleshooting.md)。安装后核对[运行配置](configuration.md)和 [WireGuard](wireguard.md)。
