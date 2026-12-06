# 连接到 VPN

启动隧道会让你的机器加入靶场网络，从而让你的工具能够访问正在运行的靶场。你的对等端在你下载配置时就已注册，因此连接只是一个动作。每次坐下来做靶场时都要执行此操作。

## 前置条件

- 已安装 WireGuard 并放好配置。参见[在 Linux 上安装 WireGuard](03_Installing_WireGuard_on_Linux.md)、[在 Windows 上安装 WireGuard](04_Installing_WireGuard_on_Windows.md)或[在 macOS 上安装 WireGuard](05_Installing_WireGuard_on_macOS.md)。

## 步骤

### Linux

1. 启动隧道：

        sudo wg-quick up ocr-vpn

2. 观察输出中的 `ip link` 和 `ip route add` 行，它们设置接口和靶场路由。

### Windows 和 macOS

1. 打开 WireGuard 应用。

2. 选择 `ocr-vpn` 隧道并点击 **Activate**。

**你应看到的效果。** 在 VPN 设置页面上，VPN Configuration 卡片的状态显示为 **Registered**，一旦握手完成，页面就会反映出实时连接信号。在 Linux 上，`wg-quick up` 的输出以靶场子网的路由行结束。

## 连接带来了什么变化

下图展示了隧道路由什么、不路由什么。

```mermaid
flowchart LR
  Y[你的机器] -->|仅靶场子网| T[ocr-vpn 隧道]
  T --> Lab[靶场目标 10.100.x.x 及相关地址]
  Y -->|其他所有流量| I[你的正常互联网连接]
```

隧道只路由靶场子网。你的互联网流量留在常规连接上，因此 VPN 不会拖慢或改道你的浏览。

!!! note
    连接状态是从平台的对等端管理器实时读取的，而不是缓存的，因此无论你刷新哪个页面，它都保持一致。

!!! warning
    在 Linux 上，如果 `wg-quick up` 报告 `ocr-vpn already exists`，说明注册了一个陈旧的连接。运行 `sudo nmcli connection delete ocr-vpn 2>/dev/null; sudo wg-quick up ocr-vpn`。`nmcli` 这一步适用于使用 NetworkManager 的系统。

!!! tip
    在封锁 UDP 的网络上，Linux 命令行隧道会回退到 443 端口上的 HTTPS 连接，因此首次连接会更慢。Windows 和 macOS 应用不会自动这样做；参见它们的安装页面。

## 下一步

确认你能访问靶场：[测试你的连接](07_Testing_Your_Connection.md)。如有失败，参见[排查 VPN 问题](08_Troubleshooting_VPN_Issues.md)。
