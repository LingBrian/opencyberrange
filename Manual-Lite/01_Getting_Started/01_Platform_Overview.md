# 平台概览

OpenCyberRange 是一个基于浏览器、用于运行动手实践型网络安全靶场的平台。你启动一个隔离的靶场环境，通过专用 VPN 连接它，完成挑战，并提交 Flag 以证明你已经完成。当你想了解自己持有哪种角色、以及你可以访问平台的哪些部分时，请阅读本页。

## 平台的使用者

平台有三种角色。你的角色决定你能看到哪些侧边栏分区，以及你能执行哪些操作。

| 角色 | 你的职责 | 你大部分时间所在的位置 |
| --- | --- | --- |
| 学生 | 启动靶场、通过 VPN 连接、提交 Flag、跟踪进度、加入课程 | Exercises、Courses、VPN Setup |
| 教师 | 管理自己的课程、分享邀请码、监控学生、生成报告 | Instructor 分区、你的课程页面 |
| 管理员 | 审批账户、管理用户与练习、配置平台、运行监控 | Admin 分区 |

管理员在设置期间创建第一个账户，并审批此后注册的每一个账户。参见[首次设置](03_First_Time_Setup.md)和[注册账户](04_Registering_an_Account.md)。

## 靶场的运作方式

你浏览练习目录，启动其中一个，平台便会为你构建一个由容器组成的专用网络。你通过 WireGuard VPN 访问靶场目标，从自己的机器或浏览器内的 RangeBox 完成挑战，并提交格式为 `OCR{...}` 的 Flag。正确的 Flag 会自动停止并销毁靶场。同一时间只运行一个靶场会话。

下图展示了从浏览到完成靶场的路径。

```mermaid
flowchart LR
  A[浏览练习] --> B[启动靶场]
  B --> C[通过 VPN 连接]
  C --> D[完成挑战]
  D --> E[提交 OCR Flag]
  E --> F[靶场停止并销毁]
```

完整的流程顺序与时限规则，参见[靶场生命周期概览](../06_Lab_Workflow_Reference/01_Lab_Lifecycle_Overview.md)和[时限与过期](../06_Lab_Workflow_Reference/05_Time_Limits_and_Expiration.md)。

## 界面速览

界面由一个左侧边栏加一个主内容区域组成。没有顶部导航栏。侧边栏将其链接分组为若干分区，你只能看到你的角色所允许的分区。

<figure markdown>

![带左侧导航侧边栏的学生仪表盘](img/navigation-sidebar.png)

<figcaption>左侧边栏承载所有导航；主区域显示当前活动视图。</figcaption>
</figure>

侧边栏分区以及能看到它们的角色：

```mermaid
flowchart TB
  Student[学生] --> OC[Ops Center]
  Student --> AC[Academy]
  Instructor[教师] --> OC
  Instructor --> AC
  Instructor --> IN[Instructor section]
  Admin[管理员] --> OC
  Admin --> AC
  Admin --> IN
  Admin --> AD[Admin section]
```

Ops Center 和 Academy 对所有人可见。Instructor 分区对教师和管理员显示。Admin 分区仅对管理员显示。Team Challenges 项仅在管理员启用相应模块时才出现，因此在你所在的部署中可能不存在。

如需逐个了解每个侧边栏项的引导说明，参见[界面导航](06_Navigating_the_Interface.md)。

## VPN 与 RangeBox

靶场目标位于你无法直接访问的专用网络上。你有两种接入方式：

- 在你自己的机器上安装 WireGuard 客户端并导入你的配置。参见[VPN 概览](../05_VPN_Setup_Guide/01_VPN_Overview.md)。
- 使用 RangeBox，这是一个已位于靶场网络内的浏览器内桌面，因此无需安装任何客户端。

!!! tip
    如果你无法在自己的机器上安装软件，RangeBox 让你可以从任意浏览器完成靶场，而无需配置 WireGuard。

## 接下来

- 确认你的机器可以运行平台：[系统要求](02_System_Requirements.md)。
- 创建你的账户：[注册账户](04_Registering_an_Account.md)。
- 登录：[登录](05_Logging_In.md)。
