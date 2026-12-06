# 在靶场内工作

Active Lab 面板是承载你在一次练习中所做一切的唯一屏幕：场景、你的目标、网络与目标详情、工作簿链接、Flag 表单、提示以及会话计时器。靶场一旦运行，你就把时间花在这里。

## 前置条件

- 一个正在运行的靶场。参见[启动靶场](04_Launching_a_Lab.md)。
- 一种访问目标的方式：VPN 隧道或浏览器内的 RangeBox 桌面。参见[通过 VPN 连接](05_Connecting_via_VPN.md)。

## 面板包含的内容

Active Lab 面板会在赛道页面上滑出。从上到下它显示：

- **Scenario**：从靶场简介渲染出的情境与目标。
- **Objectives**：要完成的事项清单。
- **Exercise Network**：靶场的子网，外加一个“Your targets:”列表，在靶场提供时列出每个节点的 IP。当它不提供时，该区域显示“Scan the network to discover target machines.”
- **Target Hostnames**：一段你可以添加到 `/etc/hosts` 文件的片段。
- **Open Workbook**：一个在新标签页中打开靶场工作簿的按钮。
- **Submit Flag**：你输入答案的表单。参见[提交 Flag](07_Submitting_Flags.md)。
- **Hints**：按时间解锁的帮助。参见[使用提示](08_Using_Hints.md)。
- 一个倒计时计时器和一个 **+1 Hour** 按钮。参见[延长靶场会话](09_Extending_a_Lab_Session.md)。

<figure markdown>

![一个运行中靶场的 Active Lab 面板，显示 Active 徽章、计时器、场景、目标和 Exercise Network](img/working-in-a-lab.png)

<figcaption>Active Lab 面板承载运行中靶场的场景、网络详情、工作簿链接、Flag 表单和提示。</figcaption>
</figure>

## 通过两种方式访问目标

你从两个起点之一攻击相同的靶场目标。下图展示了这两者。

```mermaid
flowchart LR
    subgraph 方案 A
        RB[RangeBox 浏览器桌面] --> Bridge[靶场桥接]
    end
    subgraph 方案 B
        Local[你的机器] --> WG[WireGuard 隧道] --> Bridge
    end
    Bridge --> Tgt[靶场目标 10.100.x]
```

**RangeBox** 是一个在你的浏览器中运行、且已位于靶场网络中的 Kali 或 Ubuntu 桌面。从面板启动它，它会在一个专用标签页中打开。它的工具栏提供 Reconnect、Clipboard send and get、Minimize 和 Fullscreen。RangeBox 不需要 VPN。

**你自己的机器**通过 WireGuard 隧道访问相同的目标。当你偏好本地工具时使用这种方式。

## 开始工作的步骤

1. 阅读面板顶部的 **Scenario** 和 **Objectives**。
2. 记下 **Exercise Network** 中的目标 IP；如果没有列出 IP，则计划扫描该子网。
3. 连接：从面板启动 RangeBox，或激活你的 VPN 隧道。
4. 在提供工作簿时，用 **Open Workbook** 打开它以获得分步指导。
5. 朝着目标工作，然后提交你的 Flag。

**你应当看到：**Exercise Network 区域中的目标 IP，或一条扫描网络的提示，以及连接建立后可访问的目标。

## 当某处看起来不对时

!!! note "每节点 IP 仅在某些靶场中出现"
    “Your targets:”中的目标 IP 仅在靶场构建为暴露它们时显示。其他靶场要求你扫描子网以发现主机。两者都正常。

如果某个目标不响应，参见[无法访问靶场目标](../07_Troubleshooting/05_Cannot_Reach_Lab_Target.md)。
