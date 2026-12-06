# 卸载

当你退役一个靶场时，就移除 OpenCyberRange。拆除按固定顺序进行：先停止容器并禁用平台服务，然后移除 VPN、辅助服务，最后清理防火墙规则。顺序很重要，因为后端启动时防火墙会重新应用自己。

## 前置条件

- 主机上的 root 或 `sudo` 权限。
- 对任何想保留的数据所做的备份（见下方警告）。

!!! warning "先备份数据库"
    `docker compose down -v` 会删除 `postgres_data` 卷，其中保存着每个账户、课程和结果。该删除不可逆。如果你需要这些数据，请在拆除任何东西之前，对 `ocr-db` 容器运行 `pg_dump`。

## 拆除顺序

下图展示顺序。请自上而下操作，让防火墙成为你最后刷新的东西。

```mermaid
flowchart TD
    A[停止容器，移除卷] --> B[禁用平台与辅助服务]
    B --> C[停止并禁用 WireGuard]
    C --> D[移除 Peer Manager]
    D --> E[如存在则移除 Cloudflare Tunnel]
    E --> F[清理防火墙规则]
    F --> G[可选地移除 Docker]
```

## 步骤

1. 停止容器并移除其卷，然后删除运行时目录：

   ```bash
   cd ~/opencyberrange
   docker compose down -v
   sudo rm -rf ~/opencyberrange
   ```

2. 移除你不再需要的靶场基础镜像，例如 RangeBox 和 UbuntuBox 镜像：

   ```bash
   docker image ls | grep -E 'rangebox|ubuntubox'
   docker image rm <image-id>
   ```

3. 禁用平台与辅助 systemd 单元，以免下次启动时重新创建防火墙规则：

   ```bash
   sudo systemctl disable --now ocr-platform.service
   sudo systemctl disable --now ocr-vpn-firewall.service
   sudo systemctl disable --now ocr-wstunnel.service
   sudo systemctl disable --now docker-wireguard-watcher.service
   ```

4. 停止并禁用 WireGuard，然后移除其配置：

   ```bash
   sudo systemctl disable --now wg-quick@wg0
   sudo rm -rf /etc/wireguard/*
   ```

5. 停止并禁用 Peer Manager，然后移除其目录：

   ```bash
   sudo systemctl disable --now ocr-peer-manager.service
   sudo rm -rf /opt/ocr-peer-manager
   ```

6. 如果你安装过 Cloudflare Tunnel，则将其移除（仅云部署）：禁用 `cloudflared` 服务并卸载该软件包。

7. 通过删除持久化的规则文件来清理防火墙规则：

   ```bash
   sudo rm -f /etc/iptables/rules.v4 /etc/iptables/rules.v6
   ```

8. 如果主机专用于该靶场且你希望一并移除，可选择卸载 Docker。

## 组件清单

| 组件 | 机制 | 移除方式 |
|-----------|-----------|------------|
| 核心容器 | docker compose | 第 1 步 |
| 数据库卷 | `postgres_data` 卷 | 第 1 步（`-v`） |
| 靶场基础镜像 | Docker 镜像 | 第 2 步 |
| 平台服务 | `ocr-platform.service` | 第 3 步 |
| VPN 防火墙服务 | `ocr-vpn-firewall.service` | 第 3 步 |
| WSTunnel | `ocr-wstunnel.service` | 第 3 步 |
| WireGuard 监视器 | `docker-wireguard-watcher.service` | 第 3 步 |
| WireGuard | `wg-quick@wg0` + `/etc/wireguard` | 第 4 步 |
| Peer Manager | `ocr-peer-manager.service` + `/opt/ocr-peer-manager` | 第 5 步 |
| Cloudflare Tunnel | `cloudflared` | 第 6 步 |
| 防火墙规则 | `/etc/iptables/rules.v4` / `rules.v6` | 第 7 步 |

## 注意事项

!!! warning "在刷新防火墙之前禁用服务"
    后端启动时防火墙会重新应用自己。如果你在容器或平台服务仍启用时刷新规则，重启后它们会被重新创建。务必先停止容器并禁用服务，然后再清理防火墙。

!!! warning "刷新 iptables 会清空整个系统"
    `iptables -F` 会移除主机上的每一条规则，而不只是靶场的规则。如果主机上其它软件依赖 iptables，那么删除持久化规则文件并重启，比不加区分地刷新更安全。
