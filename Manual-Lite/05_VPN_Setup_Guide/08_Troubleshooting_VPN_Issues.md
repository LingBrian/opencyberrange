# 排查 VPN 问题

大多数 VPN 问题都可归入一小串症状，并有已知的修复办法，同一张表也出现在 VPN 设置页面的 Linux Setup Instructions 面板中。当命令报错、握手始终无法完成，或隧道已启动却无法访问靶场时，使用本页。

## 前置条件

- 已安装 WireGuard 并放好配置。参见[在 Linux 上安装 WireGuard](03_Installing_WireGuard_on_Linux.md)。

## 症状、原因与修复

| 症状 | 原因 | 修复 |
| --- | --- | --- |
| `RTNETLINK answers: Operation not permitted` | 命令在无特权的情况下运行 | 使用 `sudo` 运行该命令 |
| `Unable to access interface` | 未安装 WireGuard | 安装它：`sudo apt update && sudo apt install wireguard -y` |
| `ocr-vpn already exists` | 注册了一个陈旧的连接 | `sudo nmcli connection delete ocr-vpn 2>/dev/null; sudo wg-quick up ocr-vpn` |
| 没有出现握手 | 出站流量被阻止 | 在你的网络上允许 443 端口的出站 HTTPS |
| 无法路由到 10.100.x.x | 路由未生效 | 重启隧道：`sudo wg-quick down ocr-vpn && sudo wg-quick up ocr-vpn` |
| 已连接但没有靶场流量 | 没有正在运行的靶场 | 从 Exercises 启动一个靶场，然后用 `nmap` 扫描 |

## 为什么允许 443 端口能修复缺失的握手

在封锁 UDP 的网络上，Linux 命令行隧道会把 WireGuard 封装在 443 端口上的 HTTPS 连接内。下面的决策流程展示了为什么必须允许出站 443。

```mermaid
flowchart TD
  A[隧道尝试直接使用 UDP] --> B{UDP 被允许吗？}
  B -->|是| C[通过 UDP 握手]
  B -->|否| D[回退到通过 443 的 WSS]
  D --> E{出站 443 被允许吗？}
  E -->|是| F[通过 443 握手]
  E -->|否| G[无握手]
```

!!! note
    443 端口上的回退仅在 Linux 命令行设置中运行。在 Windows 和 macOS 应用上，封锁 UDP 的网络没有自动回退；请改用[VPN 概览](01_VPN_Overview.md)中的 RangeBox。

!!! warning
    `nmcli` 修复适用于使用 NetworkManager 的 Linux 系统。在其他系统上，先用 `sudo wg-quick down ocr-vpn` 关闭隧道，再重新启动。

!!! tip
    如果状态标签显示为 **Registered**，但在重启隧道并启动靶场之后仍无法访问靶场，请让管理员重新同步你的 VPN 对等端。

## 相关排查

- 无法完成握手：参见[VPN 连接问题](../07_Troubleshooting/04_VPN_Connection_Problems.md)。
- 隧道已启动但目标不可达：参见[无法访问靶场目标](../07_Troubleshooting/05_Cannot_Reach_Lab_Target.md)。
- 确认连接健康：[测试你的连接](07_Testing_Your_Connection.md)。
