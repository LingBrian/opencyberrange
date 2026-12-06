# 通过 VPN 连接

靶场目标位于隔离的子网中，从公共互联网没有路径可以进入。WireGuard VPN 隧道是你从自己的机器访问它们的方式。把隧道设置一次，你就能连接到你启动的任何靶场。完整的平台级 VPN 指南详细涵盖每种操作系统；本页是学生侧的摘要。

## 前置条件

- 一个已登录且已批准的账户。参见[登录](../01_Getting_Started/05_Logging_In.md)。
- 为你的操作系统安装的 WireGuard 客户端。参见 [VPN 设置指南](../05_VPN_Setup_Guide/01_VPN_Overview.md)。

## 下载你的 VPN 配置

1. 在 `/vpn-setup` 打开 VPN 设置页，或点击仪表盘 VPN 卡片上的 **Setup VPN** 或 **Download Config**。
2. 下载你的 WireGuard 配置文件。
3. 把该文件导入你的 WireGuard 客户端并激活隧道。
4. 启动一个靶场并连接到它的目标 IP。

<figure markdown>

![VPN 设置页，含配置下载区域](img/vpn-setup.png)

<figcaption>VPN 设置页提供你的 WireGuard 配置下载与连接详情。</figcaption>
</figure>

首次下载配置时，平台会生成一个密钥对、为你分配一个客户端 IP，并把你注册为一个对等端。此后，仪表盘上的 VPN 卡片会显示“Registered”，并显示你的客户端 IP。

**你应当看到：**激活隧道后，你的 WireGuard 客户端报告一次握手，并且你能访问运行中靶场的 Exercise Network 区域列出的目标 IP。

## 连接如何工作

下图展示了从下载配置到访问靶场目标的路径。

```mermaid
sequenceDiagram
    participant You as 你
    participant Platform as 平台
    participant WG as WireGuard 客户端
    participant Lab as 靶场子网
    You->>Platform: 下载配置
    Platform-->>You: 带密钥与客户端 IP 的配置
    You->>WG: 导入配置并激活
    WG->>Platform: 握手，隧道建立
    You->>Lab: 通过隧道访问目标 IP
```

你的配置把靶场子网路由到隧道中。下表列出它承载的地址范围。

| 路由范围 | 用途 |
|--------------|---------|
| 10.100.0.0/14 | 靶场目标网络 |
| 10.104.0.0/13 | 靶场目标网络 |
| 10.112.0.0/12 | 靶场目标网络 |
| 10.128.0.0/9 | 靶场目标网络 |

平台 Web 界面不属于上述任何范围：你通过 HTTPS 在服务器地址访问它，而不是通过隧道。独立的 RangeBox 池（10.50.0.0/16）被有意排除，这样隧道永远不会覆盖你自己网络中的该范围。

## 当隧道无法连接时

!!! note "RangeBox 不需要 VPN"
    如果你使用浏览器内的 RangeBox 桌面，你从一台已位于靶场网络中的机器上工作，完全不需要 VPN。参见[在靶场内工作](06_Working_Inside_a_Lab.md)。

!!! warning "目标是隔离的"
    靶场子网没有互联网访问。隧道是你从自己机器进入的唯一途径。如果某个目标看似不可达，请确认隧道处于活动状态并且你的握手是近期的。参见[测试你的连接](../05_VPN_Setup_Guide/07_Testing_Your_Connection.md)。

如果你的下载成功但仍无法访问目标，参见[VPN 连接问题](../07_Troubleshooting/04_VPN_Connection_Problems.md)和[无法访问靶场目标](../07_Troubleshooting/05_Cannot_Reach_Lab_Target.md)。
