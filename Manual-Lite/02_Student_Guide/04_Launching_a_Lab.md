# 启动靶场

启动靶场会拉起它的环境并打开 Active Lab 面板，你在那里工作、提交 Flag 并管理会话。每次开始一个新练习时，你都要这样做。

## 前置条件

- 赛道页面上一个已解锁的靶场。参见[理解赛道、关卡与靶场](03_Understanding_Tracks_Levels_and_Labs.md)。
- 如果你打算从自己的机器连接，请配置好你的 VPN。参见[通过 VPN 连接](05_Connecting_via_VPN.md)。

## 开始一个练习

1. 在 `/exercises/<slug>` 打开赛道，并展开容纳你靶场的关卡。
2. 找到一个你尚未完成的已解锁靶场。它的行会显示一个 **Launch** 按钮。
3. 点击 **Launch**。平台调用 spawn 端点并打开 Active Lab 面板。环境启动期间，面板按钮会显示 **Starting...**。
4. 等待面板显示“Active”徽章、倒计时计时器和 Exercise Network 区域。

你也可以先打开面板，然后在其中按 **Start Exercise**；两条路径做的事情相同。

<figure markdown>

![一个带关卡和靶场卡片的赛道页面，包括 Launch 控件](img/track-detail.png)

<figcaption>赛道页面按关卡列出靶场；已解锁的靶场会显示一个 Launch 按钮，用于打开 Active Lab 面板。</figcaption>
</figure>

**你应当看到：**Active Lab 面板显示一个“Active”徽章、一个运行中的计时器，以及带有你的子网或目标 IP 的 Exercise Network。你的会话默认运行两小时。参见[在靶场内工作](06_Working_Inside_a_Lab.md)。

## 启动时会发生什么

下图展示了从你点击到会话运行之间的事件顺序。

```mermaid
sequenceDiagram
    participant You as 你
    participant UI as 赛道页面
    participant API as spawn 端点
    participant Eng as 容器引擎
    You->>UI: 点击 Launch
    UI->>API: 请求启动
    API->>Eng: 创建网络与容器
    Eng-->>API: 会话运行中，2 小时后过期
    API-->>UI: 打开 Active Lab 面板
    UI-->>You: Active 徽章、计时器、目标
```

## 一次只运行一个会话

!!! warning "你只能运行一个靶场会话"
    平台每个账户只允许一个活动会话。如果在一个会话运行时尝试启动第二个靶场，平台会以“You already have an active lab session. Please stop it first.”为由拒绝。在你停止当前会话之前，其他靶场上的 Launch 按钮会被禁用。参见[停止靶场](10_Stopping_a_Lab.md)。

!!! note "启动给你的是目标，而不是攻击主机"
    启动会开启靶场目标。它不会给你一台用于攻击的机器，除非你请求浏览器内的 RangeBox 桌面。你可以从自己的机器通过 VPN 连接，或者启动 RangeBox。参见[在靶场内工作](06_Working_Inside_a_Lab.md)。

如果面板显示错误状态，或靶场始终未达到“Active”，参见[靶场启动失败](../07_Troubleshooting/03_Lab_Fails_to_Start.md)。
