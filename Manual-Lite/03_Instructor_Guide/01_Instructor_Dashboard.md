# 教师仪表盘（Ops Center）

Ops Center 是你以教师身份登录后的着陆页。页面为你提供学生情况的只读实时视图：他们今天捕获了多少 Flag、此刻有多少靶场在运行，以及完成作业需要多长时间。你用它来把握班级的整体脉搏，然后再深入到具体课程。

!!! note "Lite 版中一个账户既是管理员又是教师"
    OCR Lite 运行在单个特权账户上。你同时是管理员和教师：你用同一个登录创建课程、注册学生并分配靶场。本指南中凡说“教师”的地方，指的都是你。此版本不创建单独的教师登录；那是付费版的功能。

## 前置条件

- 你已登录到该特权账户。在 OCR Lite 中，这个单一账户既是管理员又是教师，因此本指南的一切操作都用你在首次运行设置时创建的账户完成。没有单独的教师账户需要注册或审批。
- 至少有一个课程分配给你，这样数字才有数据可报告。参见[创建课程](02_Creating_a_Course.md)。

## 所在位置

Ops Center 从左侧边栏的 **Dashboard** 入口打开。平台会自动把教师和管理员账户路由到 Ops Center；学生则落在学生仪表盘。

<figure markdown>

![显示 Flags Today、Active Now、Avg Completion 卡片和 Pulse 图表的 Ops Center](img/instructor-dashboard.png)

<figcaption>Ops Center：顶部三张统计卡片、Pulse 活动图表，以及下方的 Live Operations Feed。</figcaption>
</figure>

## 解读三张统计卡片

这些卡片汇总了你活动课程中已注册学生的活动。

| 卡片 | 它显示什么 |
|------|---------------|
| Flags Today | 今天提交的正确 Flag 数量、一条 7 天的迷你趋势线，以及有贡献的学生人数。 |
| Active Now | 此刻正在运行的靶场会话数量。没有任何会话运行时，卡片显示“No active sessions”。 |
| Avg Completion | 今天以分钟计的平均完成时间，按你课程的典型用时进行颜色标记。绿色表示比平常快，琥珀色表示较慢。当没有任何完成记录带时间时，卡片显示“no data yet”。 |

## 筛选与阅读信息流

1. 使用预设胶囊按钮（**1h**、**6h**、**24h**、**7d**、**Custom**）设置时间窗口。选择 **Custom** 可用日期选择器输入精确的开始和结束时间。
2. 用 **All Courses** 和 **All Students** 下拉菜单缩小视图，聚焦于一个课程或一名学生。
3. 阅读三张卡片以获取总体数字。
4. 浏览 **The Pulse** 图表以了解随时间变化的活动。图表在不超过 48 小时的窗口内按小时分组，更长的窗口按天分组。没有可绘制的数据时，它显示“No activity data yet”。
5. 查看 **Live Operations Feed** 表格（User、Event、Target、Time）。使用刷新按钮拉取最新事件，用 **Load More** 逐页回溯更早的历史。

**你应当看到：**卡片、图表和信息流都反映你所选的时间窗口以及课程或学生。只有当 Privacy Mode 打开时，信息流中的用户名才会被遮蔽；该模式是可选侧边栏开关，默认关闭。

## 导出报告

1. 设置你想要捕获的筛选条件。
2. 在导出格式选择器中选择 **PDF** 或 **CSV**。
3. 点击 **Download Report**。

**你应当看到：**浏览器下载一份当前筛选视图的报告。

## 仪表盘统计什么

下图展示 Ops Center 的数字从哪里来，以及在任何内容渲染之前范围是如何应用的。

```mermaid
sequenceDiagram
    participant UI as Ops Center
    participant API as Dashboard API
    participant Scope as 范围过滤器
    UI->>API: 请求统计数据、脉冲、信息流
    API->>Scope: 限定到你的活动课程
    Scope->>Scope: 保留你拥有的课程中的学生
    Scope->>Scope: 丢弃管理员诊断操作
    Scope-->>API: 过滤后的活动
    API-->>UI: 卡片、图表、信息流
```

作为教师，Ops Center 只统计你拥有的、当前处于**活动**状态的课程中的学生。已归档课程的学生会从数字中消失。

!!! note
    管理员诊断活动被排除在每一项统计、Pulse 图表和信息流之外，因此平台维护工作不会歪曲你的班级数字。

!!! tip
    Avg Completion 只统计记录了大于零的时间的完成记录。非常快或瞬间解决的靶场可能不计入平均值。

卡片上方的 System Health 栏仅对管理员显示。作为教师，你不会看到它。

要获得更深入的每名学生详情，打开一个课程并使用[监控学生进度](09_Monitoring_Student_Progress.md)中所述的 Students 子标签页。
