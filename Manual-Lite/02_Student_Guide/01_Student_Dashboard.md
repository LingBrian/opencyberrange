# 学生仪表盘

仪表盘是你登录后的着陆页。页面告诉你接下来该做什么、你已经走了多远、你的 VPN 是否就绪，以及你在课程中的位置。任何时候想快速了解训练进度，都可以打开它。

## 前置条件

- 一个已由管理员批准的账户。参见[注册账户](../01_Getting_Started/04_Registering_an_Account.md)。
- 一次成功的登录。参见[登录](../01_Getting_Started/05_Logging_In.md)。

## 仪表盘显示的内容

登录后，平台会把你路由到 `/dashboard` 并渲染学生视图。页眉以“Welcome, {your username}”向你问候。页眉下方最多有四张卡片。

<figure markdown>

![带有 Next Objective、My Progress、VPN Status 和 Rank 卡片的学生仪表盘](img/student-dashboard.png)

<figcaption>学生仪表盘显示你的下一个目标、总体进度、VPN 状态和你的课程排名。</figcaption>
</figure>

| 卡片 | 它告诉你什么 | 卡片上的操作 |
|------|-------------------|--------------------|
| Next Objective | 平台建议的下一个赛道、关卡和靶场名称。没有剩余内容时显示“All labs completed#”。 | “Resume Training”，它会打开 Exercises hub |
| My Progress | 一个进度条，以及“X / Y labs completed”，统计你可用的靶场 | 无 |
| VPN Status | 一个状态点，显示“Registered”或“Not Configured”，并在存在时显示你分配的客户端 IP | “Download Config”或“Setup VPN”，它会打开 VPN 设置页 |
| Your Rank | “#N in {course name}”，你在课程看板上的排名 | 无 |

## 从仪表盘进入训练

1. 阅读 **Next Objective** 卡片，了解建议的赛道、关卡和靶场。
2. 点击 **“Resume Training”**。平台会在 `/exercises` 打开 Exercises hub。
3. 在 hub 中选择一个赛道，并打开你想要的靶场。参见[浏览练习](02_Browsing_Exercises.md)。

**你应当看到：**Exercises hub 加载出你的赛道卡片及其进度条。

## 卡片未出现时

!!! note "Rank 卡片是有条件的"
    **Your Rank** 卡片仅当你已加入一个已分配靶场的活动课程时才会出现。如果你尚未加入课程，或你的课程尚未分配靶场，该卡片会保持隐藏。参见[加入课程](12_Joining_a_Course.md)。

!!! tip "尽早设置你的 VPN"
    新账户的 VPN 卡片会显示“Not Configured”以及一个 **Setup VPN** 按钮。靶场目标位于隔离的子网中，你只能通过隧道访问它们，因此请在首次做靶场前下载你的配置。参见[通过 VPN 连接](05_Connecting_via_VPN.md)。

**My Progress** 进度条只统计对你处于活动状态且可见的靶场。推进它的是解出 Flag；打开或停止靶场不会推进它。参见[跟踪你的进度](11_Tracking_Your_Progress.md)。

## 靶场会话如何走过其生命周期

你的仪表盘和靶场面板反映同一套会话生命周期。下图展示了靶场会话从启动到完成所经过的状态。

```mermaid
stateDiagram-v2
    [*] --> Available
    Available --> Starting: 启动
    Starting --> Running: 容器已启动
    Starting --> Error: 启动失败
    Running --> Completed: 正确 Flag
    Running --> Available: 停止
    Running --> Expired: 时间用尽
    Completed --> [*]
    Expired --> Available
    Error --> Available
```

正确的 Flag 会把会话推进到 Completed 并销毁环境。停止会把靶场带回 Available，但不把它标记为完成。参见[靶场状态说明](../06_Lab_Workflow_Reference/06_Lab_Statuses_Explained.md)。

如果仪表盘无法加载或你的登录失败，参见[登录问题](../07_Troubleshooting/01_Login_Issues.md)。
