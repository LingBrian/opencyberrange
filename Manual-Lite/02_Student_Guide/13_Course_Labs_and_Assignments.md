# 课程靶场与作业

完成教师在一门课程内为你分配的靶场。从课程视图解出一个靶场会计入课程看板，并打开课程 wiki 而不是公开赛道 wiki。

## 前置条件

- 已注册一门活动课程。参见[加入课程](12_Joining_a_Course.md)。

## 课程视图

从你的课程列表打开一门课程，即可进入其标签页：

- **Exercises**：作业及其靶场。
- **Scoreboard**：课程排行榜。参见[查看看板](14_Viewing_the_Scoreboard.md)。
- **Achievements**：你在课程中获得的徽章。参见[成就与徽章](15_Achievements_and_Badges.md)。

Exercises 标签页把靶场按作业分组。每个作业列出其靶场，标题显示它包含多少个练习。被锁定的作业会显示 “This assignment is locked by your instructor”，直到你的教师将其解锁。演练靶场带有蓝色的 **Drill** 徽章。

<figure markdown>

![显示作业及其已分配靶场的课程 Exercises 标签页](img/course-labs.png)

<figcaption>Exercises 标签页列出每个作业及其靶场；被锁定的作业会显示提示，而演练靶场带有 Drill 徽章。</figcaption>
</figure>

## 步骤

1. 从 **Courses** 打开该课程。
2. 停留在 **Exercises** 标签页。
3. 找到未锁定的作业，然后点击其中分配的靶场。
4. 像平时一样启动靶场并解出它。参见[启动靶场](04_Launching_a_Lab.md)和[提交 Flag](07_Submitting_Flags.md)。

**你应当看到：**靶场在打开时会附带课程上下文。当你提交正确的 Flag 时，这次解出会计入课程看板，而 “Open Workbook” 按钮指向课程 wiki。

下图显示课程靶场如何计入课程评分。

```mermaid
flowchart LR
    A[打开课程] --> B[Exercises 标签页]
    B --> C[打开分配的靶场]
    C --> D[启动并解出]
    D --> E[带着课程上下文提交 Flag]
    E --> F[分数与成就更新]
```

## 仅课程靶场

有些靶场只通过课程分配。仅课程靶场不会出现在主 Exercises hub 中；你只能从课程视图访问它们。即使赛道的顺序锁定本会隐藏它们，它们也能打开，因为你的注册授予了访问权限。

!!! note "课程 wiki 需要活动注册"
    课程工作簿仅在课程处于活动状态且你已注册时才会打开。已结束或未激活的课程会在你打开其 wiki 时返回访问错误。

!!! warning "被锁定的作业由教师控制"
    如果某作业显示 “This assignment is locked by your instructor”，你暂时无法打开其靶场。请等你的教师解锁它。

如果课程靶场无法打开，或它的工作簿被阻断，参见[无法访问靶场目标](../07_Troubleshooting/05_Cannot_Reach_Lab_Target.md)。
