# 监控学生进度

课程内的 Students 子标签页显示你的名册，并为每名学生显示按靶场细分的状态、得分、尝试次数和已用提示。你用它来查看谁跟得上、谁卡住了，以及哪些练习需要关注。

## 前置条件

- 你至少拥有一个课程。课程创建仅限管理员；参见[创建课程](02_Creating_a_Course.md)。
- 学生已完成注册，无论是通过管理员还是通过你的课程邀请码。参见[生成与分享邀请码](04_Generating_and_Sharing_Invite_Codes.md)。

## 打开名册

1. 在左侧边栏中，选择 **Instructor Panel**。
2. 在 **My Courses** 标签页中，点击你想查看的课程。
3. 点击 **Students** 子标签页。

**你应当看到：**一个表格，每名已注册学生一行，列出 **Username**、**Email**、**Enrolled** 日期以及 **Actions** 列。用户名和邮箱默认完整显示；打开 Privacy Mode（可选侧边栏开关）可将其遮蔽为部分值。

<figure markdown>

![带已注册名册和邀请码的课程管理器 Students 子标签页](img/course-students.png)

<figcaption>Students 子标签页列出每名已注册学生及其逐行操作，只有在 Privacy Mode 打开时其标识符才被遮蔽。</figcaption>
</figure>

## 展开学生以查看逐靶场进度

1. 在某学生的行中，点击 **View Exercises** 展开该行。
2. 阅读嵌套表格。

**你应当看到：**一个逐靶场表格，列为 **Exercise**、**Status**（Completed 或 Incomplete）、**Score**、**Attempts**、**Hints**，以及一个 **Reset** 操作。Reset 按钮只出现在该学生已完成的靶场上。要重置某个靶场，参见[重置学生靶场](11_Resetting_a_Student_Lab.md)。

## 在 Ops Center 查看实时活动

课程名册为你提供某一时刻的视图。要查看跨所有课程的持续信息流，请打开 Ops Center。

1. 在左侧边栏中，选择 **Dashboard**。
2. 阅读 **Flags Today**、**Active Now** 和 **Avg Completion** 卡片。
3. 滚动到 **Live Operations Feed**，点击 **Refresh** 拉取最新事件。

**你应当看到：**三张统计卡片汇总你活动课程中今天的活动，信息流列出最近的事件（User、Event、Target、Time）。打开 Privacy Mode 时用户名会被遮蔽。

信息流在你点击 **Refresh** 或 **Load More** 时刷新。它不会自行流式更新，因此要刷新才能看到最新事件。

!!! note
    Ops Center 的统计只计入你的**活动**课程。已归档课程的学生会从卡片和信息流中消失。关于归档状态如何影响报表，参见[归档课程](13_Archiving_a_Course.md)。

!!! tip
    打开 Privacy Mode（可选侧边栏开关，默认关闭）可在名册和信息流中遮蔽标识符。避免对包含真实学生邮箱的名册截图或分享。

如果学生报告某个靶场无法完成，请先对照 [Flag 未被接受](../07_Troubleshooting/06_Flag_Not_Accepted.md) 确认症状，然后再重置其尝试。
