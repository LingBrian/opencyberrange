# VPN 连接问题

当你的 WireGuard 隧道无法建立或不显示握手时，请使用本页。平台通过每用户 VPN 访问靶场目标，大多数失败都可追溯到过期的配置、相互竞争的隧道，或未在运行的靶场。下面的检查清单用于定位原因；完整的设置细节见《VPN 配置指南》。

## 前置条件

- 已为你的操作系统安装 WireGuard。参见[在 Linux 上安装 WireGuard](../05_VPN_Setup_Guide/03_Installing_WireGuard_on_Linux.md)、[Windows](../05_VPN_Setup_Guide/04_Installing_WireGuard_on_Windows.md) 或 [macOS](../05_VPN_Setup_Guide/05_Installing_WireGuard_on_macOS.md)。
- 一个已下载的 VPN 配置。参见[下载你的 VPN 配置](../05_VPN_Setup_Guide/02_Downloading_Your_VPN_Config.md)。
- 一个正在运行、可供访问的靶场。参见[启动靶场](../02_Student_Guide/04_Launching_a_Lab.md)。

## 隧道如何运作

VPN 页面位于 `/vpn-setup`。你下载一个 `.conf` 文件，并用 `wg-quick` 把隧道建立起来。配置带有一个钩子，会安装并启动 WebSocket 中继（wstunnel），由它承载 WireGuard 流量。你的 VPN 状态可在仪表盘和 VPN 页面上看到。

## 症状、原因与修复

| 症状 | 原因 | 修复 |
| --- | --- | --- |
| 隧道已建立，但没有最近的握手 | 中继或防火墙阻断了路径 | 把隧道关闭再重新建立；如果仍然如此，重新下载配置，让你的对等端重新注册 |
| 隧道完全无法启动 | 另一个活动 VPN 正在劫持你的路由 | 断开其他任何 VPN，然后建立此隧道 |
| 已连接，但无法访问任何目标 | 靶场不处于 running 状态，因此没有任何可访问的对象 | 启动靶场并确认它显示 running，然后重试。参见[无法访问靶场目标](05_Cannot_Reach_Lab_Target.md) |
| 之前可用，重新下载后就失败 | 重新注册对等端会轮换密钥，因此旧配置已过期 | 使用刚下载的配置并重新连接 |
| 长时间间隔后状态显示没有对等端 | 你的对等端需要重新同步 | 管理员可以用 **“Sync VPN”** 重新注册你的对等端，这也会刷新防火墙规则 |

!!! tip
    重新下载配置并重新连接能修复大多数卡住的隧道，因为每次下载都会重新注册你的对等端，并轮换中继所期望的密钥。

!!! warning
    两个活动 VPN 隧道会争夺路由表。在建立平台隧道之前，请断开所有其他 VPN。

## 隧道路径

下图展示了你的流量从你的机器到靶场目标所经过的路径。

```mermaid
flowchart LR
  A[你的机器 WireGuard] --> B[wstunnel WebSocket 中继]
  B --> C[平台服务器]
  C --> D[靶场桥接网络]
  D --> E[靶场目标]
```

## 相关页面

- [排查 VPN 问题](../05_VPN_Setup_Guide/08_Troubleshooting_VPN_Issues.md)
- [测试你的连接](../05_VPN_Setup_Guide/07_Testing_Your_Connection.md)
- [无法访问靶场目标](05_Cannot_Reach_Lab_Target.md)
