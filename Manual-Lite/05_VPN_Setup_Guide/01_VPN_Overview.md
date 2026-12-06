# VPN 概览

要从自己的机器访问靶场目标，你需要通过 WireGuard VPN 隧道连接。VPN 设置页面还提供 RangeBox，它是一个基于浏览器的 Linux 桌面，无需 VPN，也无需本地工具。在启动靶场之前，请阅读本页以确定哪种访问方式适合你的情况。

## 访问靶场的两种方式

每个靶场都运行在未暴露于公网的隔离网络上。你可以通过以下两种方式之一接入该网络，二者并排显示在 VPN 设置页面上。

<figure markdown>

![VPN 设置页面，显示 VPN Configuration 卡片与 RangeBox 卡片](img/vpn-overview.png)

<figcaption>VPN 设置页面把 VPN Configuration 卡片与 RangeBox 备选方案并排展示。</figcaption>
</figure>

VPN Configuration 卡片让你下载 WireGuard 配置文件、在本地安装 WireGuard 并启动隧道。随后你自己的终端、浏览器和工具就能直接访问靶场目标。安装 WireGuard 并启用接口需要本地管理员或 sudo 权限。

RangeBox 卡片会启动一个运行在平台内的 Kali 或 Ubuntu 桌面，它出现在你的浏览器标签页中。无需 VPN、无需安装，也无需你机器上的管理员权限。RangeBox 的容量有限：卡片会显示正在运行的会话数与上限，资源池已满时启动按钮会被禁用。

## VPN 数据路径

下图展示了通过 VPN 连接时，流量如何从你的机器到达靶场目标。

```mermaid
flowchart LR
  T[你的工具] --> W[WireGuard 接口 ocr-vpn]
  W --> N[加密隧道]
  N --> G[平台 VPN 网关]
  G --> L[靶场目标子网]
  L --> X[靶场容器]
```

隧道只承载靶场子网。你的正常互联网流量不会经过 VPN，因此在隧道启动期间，浏览和其他连接仍走你的常规网络。参见[在 Linux 上安装 WireGuard](03_Installing_WireGuard_on_Linux.md)，了解该配置所路由的确切子网。

## 选择一种方式

使用下面的流程来挑选适合你的机器与网络的访问方式。

```mermaid
flowchart TD
  A[你能在自己的机器上安装 WireGuard 并运行 sudo 吗？] -->|能| B[使用 VPN]
  A -->|不能| C[使用 RangeBox]
  B --> D{你的网络会封锁 UDP 吗？}
  D -->|否| E[直连 WireGuard 隧道]
  D -->|是，Linux| F[通过 443 端口的 WSS 回退]
  D -->|是，Windows 或 macOS| C
  C --> G[浏览器桌面，无需本地设置]
```

!!! tip
    如果你无法在自己的机器上安装软件、处于受限或访客网络，或希望快速开始，请使用 RangeBox。VPN 能给你自己的工具和完全的控制权，但需要本地设置。

!!! note
    RangeBox 的容量是共享的。当卡片显示 Unavailable 或资源池已满时，请稍等并重试，或改用 VPN。

## 下一步

- VPN 方式：[下载 VPN 配置](02_Downloading_Your_VPN_Config.md)，然后进入你所用平台的安装页面。
- 连接问题：[排查 VPN 问题](08_Troubleshooting_VPN_Issues.md)。
