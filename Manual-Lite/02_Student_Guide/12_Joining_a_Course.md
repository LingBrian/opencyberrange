# 加入课程

加入课程以访问其分配的靶场、课程 wiki、看板和成就。你使用教师分享的邀请码加入。

## 前置条件

- 一个已获批准的账户。参见[注册账户](../01_Getting_Started/04_Registering_an_Account.md)。
- 一个来自你教师的邀请码。

## 两个入口点

你可以从两个界面之一加入课程，两者提交同一个邀请码：

- 课程页面上的 **Join a Course** 卡片。
- 你个人资料上的 Course Enrollment 分区。参见[查看你的个人资料](16_Viewing_Your_Profile.md)。

## 步骤

1. 从侧边栏打开 **Courses**。
2. 在 **Join a Course** 卡片中，将教师给你的邀请码输入到邀请码字段。
3. 点击 **“Join”**。处理期间按钮显示 “Joining...”。
4. 阅读字段下方的消息。成功时会确认注册，课程会出现在你的课程列表中。

**你应当看到：**一条成功消息，以及你的列表中出现一张新的课程卡片。打开该卡片即可进入课程练习、看板和成就。

<figure markdown>

![含 Join a Course 卡片和已注册课程卡片的课程页面](img/course-list.png)

<figcaption>课程页面列出你已注册的课程，并提供用于加入新课程的邀请码字段。</figcaption>
</figure>

下图显示从收到邀请码到看到课程的过程。

```mermaid
flowchart LR
    A[教师分享邀请码] --> B[输入邀请码并点击 Join]
    B --> C{邀请码有效且课程活动？}
    C -->|是| D[创建注册]
    C -->|否| E[错误消息]
    D --> F[课程出现在课程列表中]
```

## 加入错误

| 消息 | 原因 | 修复 |
|---------|-------|-----|
| Invalid invite code or course is not active | 邀请码错误或课程未激活 | 与你的教师确认准确邀请码 |
| This course has ended | 课程结束日期已过 | 询问你的教师课程是否仍开放 |
| Already enrolled in this course | 你已经加入 | 从你的列表中打开该课程 |

!!! note "未激活课程保持隐藏"
    即使你已注册，未激活的课程也不会出现在你的课程列表中。你只会看到活动注册。

!!! tip "邀请码区分大小写"
    按给定内容原样输入邀请码。末尾多余的空格或更改字母大小写都会产生 “Invalid invite code” 错误。

注册之后，请在[课程靶场与作业](13_Course_Labs_and_Assignments.md)页面完成分配的靶场。
