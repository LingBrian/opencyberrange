# 在 Windows 上安装 WireGuard

在 Windows 上，你使用官方 WireGuard 应用导入配置文件并激活隧道。平台不提供 Windows 设置面板；你下载的配置是标准 WireGuard 配置，无需编辑即可导入。按照本页操作从 Windows 机器连接。

## 前置条件

- 已下载配置文件 `ocr-vpn.conf`。参见[下载 VPN 配置](02_Downloading_Your_VPN_Config.md)。
- 有权在你的机器上安装 WireGuard 应用。

## 步骤

1. 从 wireguard.com 安装适用于 Windows 的 WireGuard 应用，然后打开它。

2. 点击 **Add Tunnel**（其旁边的箭头提供 **Import tunnel(s) from file**），然后选择你的 `ocr-vpn.conf` 文件。

3. 选中新的隧道后，点击 **Activate**。

**你应看到的效果。** 隧道行会变为活动状态，并显示一个公钥、allowed IPs 下的靶场子网，以及流量开始流动后出现的 **Latest handshake** 时间。来自平台的 VPN IP 会出现在隧道详情中。回到 VPN 设置页面，状态显示为 **Registered**。

## Windows 与 Linux 的不同之处

配置文件带有 shell 钩子，用于安装 443 端口回退和被动靶场镜像。Windows 应用不会运行这些钩子，因此适用下图。

```mermaid
flowchart TD
  A{你的网络会封锁 UDP 吗？} -->|否| B[隧道正常连接]
  A -->|是| C[Windows 应用没有自动 443 回退]
  C --> D[手动运行 wstunnel，或改用 RangeBox]
```

| 特性 | Linux 命令行 | Windows 应用 |
| --- | --- | --- |
| 靶场子网的分离隧道路由 | 是 | 是 |
| 在封锁 UDP 的网络上的自动 443 回退 | 是 | 否 |
| 被动靶场镜像接口 | 是 | 否 |

!!! warning
    在封锁 UDP 的网络上，Windows 应用不会自行回退到 443 端口。如果你的握手始终无法完成，你的网络可能正在封锁 UDP。请使用[VPN 概览](01_VPN_Overview.md)中的 RangeBox，如果你有把握，也可以手动运行 wstunnel。

!!! note
    重新下载配置会得到相同的密钥和 VPN IP，因此你可以重新导入而无需重新注册。

## 下一步

确认连接可用：[测试你的连接](07_Testing_Your_Connection.md)。如遇问题，参见[排查 VPN 问题](08_Troubleshooting_VPN_Issues.md)。
