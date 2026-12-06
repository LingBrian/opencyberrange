# 界面导航

界面由一个左侧边栏加一个主内容区域组成，你几乎所有的操作都从侧边栏链接开始。登录后请阅读本页，了解每个分区的作用以及你的角色为你提供哪些链接。

## 前置条件

- 一个已登录的会话。参见[登录](05_Logging_In.md)。

## 布局

平台将所有导航都放在左侧边栏中。没有顶部导航栏。仅有的其他全局元素是右上角一个浮动的主题切换按钮，以及当管理员以其他用户身份查看平台时横跨顶部的一条模拟登录横幅。

<figure markdown>

![带展开的左侧导航侧边栏的学生仪表盘](img/navigation-sidebar.png)

<figcaption>侧边栏容纳所有导航链接；主区域渲染所选页面。</figcaption>
</figure>

下图展示了布局如何组合在一起，以及仪表盘在何处按角色分流。

```mermaid
flowchart TB
  App[应用布局] --> Banner[模拟登录横幅]
  App --> Theme[主题切换]
  App --> Sidebar[左侧边栏]
  App --> Main[主内容区域]
  Main --> DR{角色}
  DR -->|学生| SD[学生仪表盘]
  DR -->|教师或管理员| ID[教师与管理员仪表盘]
```

## 侧边栏分区

侧边栏将链接分组为若干分区。你只能看到你的角色所允许的分区。

| 分区 | 链接 | 谁可见 |
| --- | --- | --- |
| Ops Center | Dashboard、VPN Setup | 所有人 |
| Academy | Courses、Exercises，以及在该模块启用时的 Activities | 所有人 |
| Team Challenges | 可选模块链接，仅在管理员启用相应模块时各自显示 | 所有人，当某个模块启用时 |
| Instructor | My Courses、Exercises | 教师和管理员 |
| Admin | Users、Courses、Exercises、Monitoring、System、Settings、Workbook | 仅管理员 |

Team Challenges 链接是有条件的。只有当管理员开启相应模块时，平台才会显示某个 Team Challenges 链接，因此在你所在的部署中该分区可能为空或不存在。

## 页脚控件

在侧边栏底部，你会看到：

- **“Profile”**，用于打开你的个人资料页。
- **“Logout”**，用于结束你的会话。
- **“Privacy Mode”**（仅教师和管理员），一个可在你所见的视图中隐藏学生姓名的开关。

## 折叠侧边栏

使用侧边栏顶部的 V 形箭头按钮，可将其折叠成一条窄条并再次展开。折叠可为靶场控制台和宽表格腾出水平空间。

!!! tip
    在靶场控制台内操作时，用该 V 形箭头折叠侧边栏，以便控制台有更多空间。

!!! note
    Admin 中的 “Workbook” 链接会在新的浏览器标签页中打开工作簿 wiki。其他链接则在同一个标签页内导航。

## 下一步去哪

- 学生：从[浏览练习](../02_Student_Guide/02_Browsing_Exercises.md)或[学生仪表盘](../02_Student_Guide/01_Student_Dashboard.md)开始。
- 教师：从[教师仪表盘](../03_Instructor_Guide/01_Instructor_Dashboard.md)开始。
- 先配置靶场访问：[VPN 概览](../05_VPN_Setup_Guide/01_VPN_Overview.md)。
