# 系统要求

你通过网页浏览器访问平台，并通过 WireGuard VPN 访问靶场目标。请在注册前阅读本页，以便了解你自己的机器需要哪些软件和网络访问条件。

## 你需要什么

平台是一个浏览器应用，因此它不会在你的计算机上安装任何东西，也不会检查你的操作系统或浏览器版本。以下要求只是为了让体验顺畅而给出的实用建议。

| 要求 | 详情 |
| --- | --- |
| 网页浏览器 | 最新版本的 Chrome、Firefox、Edge 或 Safari。必须启用 JavaScript。 |
| 到平台的网络 | 到平台地址的 TCP 443 出站 HTTPS。 |
| VPN 客户端 | 用于从你自己的机器访问靶场目标的 WireGuard 客户端。参见[在 Linux 上安装 WireGuard](../05_VPN_Setup_Guide/03_Installing_WireGuard_on_Linux.md)、[Windows](../05_VPN_Setup_Guide/04_Installing_WireGuard_on_Windows.md)或 [macOS](../05_VPN_Setup_Guide/05_Installing_WireGuard_on_macOS.md)。 |
| VPN 网络路径 | 到平台的 UDP 51820 出站，以便 WireGuard 隧道能够连接。 |
| 账户 | 一个已注册且经管理员审批的账户。参见[注册账户](04_Registering_an_Account.md)。 |

## 何时可以跳过 VPN

如果你无法安装 WireGuard 客户端，或你的网络封锁了 UDP 51820，请改用 RangeBox。RangeBox 是一个已位于靶场网络内的浏览器内桌面，因此你仅通过浏览器即可访问靶场目标。参见[VPN 概览](../05_VPN_Setup_Guide/01_VPN_Overview.md)。

!!! note
    某个靶场是否需要 VPN 取决于平台的部署方式。在面向互联网的部署中，你通过 WireGuard 连接或使用 RangeBox；靶场运行后，靶场页面会告诉你目标地址。

## 关于较小屏幕的说明

在较小屏幕上侧边栏会变窄，你可以用侧边栏顶部的 V 形箭头按钮将其折叠或展开。没有单独的菜单图标。笔记本电脑或台式机屏幕为靶场控制台和仪表盘提供最大的空间。

!!! tip
    如果靶场页面或控制台显得拥挤，用该 V 形箭头折叠侧边栏以腾出水平空间。

如果设置后连接遇到问题，参见[VPN 问题排查](../05_VPN_Setup_Guide/08_Troubleshooting_VPN_Issues.md)。
