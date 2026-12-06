# 下载 VPN 配置

你的 WireGuard 配置文件包含你的机器加入靶场网络所需的密钥与路由。你从 VPN 设置页面下载一次；平台在首次请求时生成它，自动注册你的对等端，并在之后每次下载时复用同一文件。请在安装 WireGuard 或连接之前完成此操作。

## 前置条件

- 一个平台账户和一个活动会话。参见[登录](../01_Getting_Started/05_Logging_In.md)。
- 对访问方式做出决定。参见[VPN 概览](01_VPN_Overview.md)。

## 步骤

1. 从侧边栏打开 VPN 设置页面。VPN Configuration 卡片会显示一个 **Status** 值，在你尚未获取文件之前显示 **Not Downloaded**。

2. 点击 **Download VPN Config**。

3. 你的浏览器会保存一个名为 `ocr-vpn.conf` 的文件。请保持这个确切的名称；安装和连接命令都引用它。

<figure markdown>

![带有状态标签和 Download VPN Config 按钮的 VPN Configuration 卡片](img/vpn-download.png)

<figcaption>VPN Configuration 卡片显示你的状态和 Download VPN Config 按钮。</figcaption>
</figure>

**你应看到的效果。** 下载完成后，卡片状态变为 **Registered**，并出现一个 **Your VPN IP** 值。平台会为你分配靶场网络上的固定地址，并在后台注册你的对等端；没有单独的注册步骤。

## 生命周期是什么样的

下面的时序图展示了当你点击 Download VPN Config 时发生的情况。

```mermaid
sequenceDiagram
  participant You as 浏览器
  participant API as 平台
  You->>API: 点击 Download VPN Config
  API->>API: 生成密钥对并分配 VPN IP（仅首次）
  API->>API: 保存配置并注册你的对等端
  API-->>You: 返回 ocr-vpn.conf
  You->>You: 保存文件，将状态刷新为 Registered
```

## 文件里有什么

该配置采用分离隧道（split-tunnel）。它只路由靶场子网，让你的正常互联网流量留在常规连接上。它不设置 DNS 服务器，也不路由全部流量。如果你的网络封锁 UDP，该文件还会带一个回退方案，把隧道封装在 443 端口上的 HTTPS 连接内，因此首次连接时可能会多花几秒钟来安装该组件。

!!! note
    该文件只生成一次并复用。之后每次下载都会给你相同的密钥和相同的 VPN IP，因此重新下载时无需重新注册。

!!! warning
    把隧道封装在 443 端口上的回退方案是一个 shell 钩子，仅在 Linux 命令行设置中运行。Windows 和 macOS 应用会忽略它。参见[在 Windows 上安装 WireGuard](04_Installing_WireGuard_on_Windows.md)和[在 macOS 上安装 WireGuard](05_Installing_WireGuard_on_macOS.md)。

!!! tip
    某些端点安全工具会把文件内的自动安装钩子标记为可疑。如果下载被阻止或被隔离，请允许该文件，或改用[VPN 概览](01_VPN_Overview.md)中的 RangeBox。

如果下载失败，你的浏览器会显示消息 "Failed to download VPN configuration. Please try again."。请重试该按钮，如果仍然失败，参见[排查 VPN 问题](08_Troubleshooting_VPN_Issues.md)。

## 下一步

安装适用于你的平台的 WireGuard：

- [在 Linux 上安装 WireGuard](03_Installing_WireGuard_on_Linux.md)
- [在 Windows 上安装 WireGuard](04_Installing_WireGuard_on_Windows.md)
- [在 macOS 上安装 WireGuard](05_Installing_WireGuard_on_macOS.md)
