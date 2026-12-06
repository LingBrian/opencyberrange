# 在 macOS 上安装 WireGuard

在 macOS 上，你使用 Mac App Store 中的 WireGuard 应用导入配置文件并激活隧道。平台不提供 macOS 设置面板；你下载的配置是标准 WireGuard 配置，无需编辑即可导入。按照本页操作从 Mac 连接。

## 前置条件

- 已下载配置文件 `ocr-vpn.conf`。参见[下载 VPN 配置](02_Downloading_Your_VPN_Config.md)。
- 有权在你的 Mac 上安装应用并授予网络访问权限。

## 步骤

1. 从 Mac App Store 安装 WireGuard，然后打开它。

2. 点击 **Import tunnel(s) from file**，然后选择你的 `ocr-vpn.conf` 文件。

3. 如果 macOS 请求允许 WireGuard 网络扩展，请批准它。然后选中该隧道并点击 **Activate**。

**你应看到的效果。** 隧道会显示为活动状态，allowed IPs 下有靶场子网，以及流量开始流动后出现的 **Latest handshake** 时间。来自平台的 VPN IP 会出现在隧道详情中。回到 VPN 设置页面，状态显示为 **Registered**。

从下载到隧道可用的流程如下所示。

```mermaid
flowchart LR
  D[下载 ocr-vpn.conf] --> I[在 WireGuard 应用中导入隧道]
  I --> P[批准网络扩展]
  P --> A[激活隧道]
  A --> H[出现 Latest handshake]
  H --> R[VPN 设置页面显示 Registered]
```

## macOS 与 Linux 的不同之处

该配置带有 shell 钩子，用于 443 端口回退和被动靶场镜像。macOS 应用不会运行这些钩子。

| 特性 | Linux 命令行 | macOS 应用 |
| --- | --- | --- |
| 靶场子网的分离隧道路由 | 是 | 是 |
| 在封锁 UDP 的网络上的自动 443 回退 | 是 | 否 |
| 被动靶场镜像接口 | 是 | 否 |

!!! warning
    在封锁 UDP 的网络上，macOS 应用不会自行回退到 443 端口。如果握手始终无法完成，你的网络可能正在封锁 UDP。请改用[VPN 概览](01_VPN_Overview.md)中的 RangeBox。

!!! note
    macOS 可能在你首次激活隧道时请求网络扩展权限。没有它，隧道无法路由流量。

## 下一步

确认连接可用：[测试你的连接](07_Testing_Your_Connection.md)。如遇问题，参见[排查 VPN 问题](08_Troubleshooting_VPN_Issues.md)。
