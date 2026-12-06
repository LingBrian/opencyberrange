# 查看课程看板

课程看板按总分和已完成靶场数为已注册学生排名，并附逐靶场得分明细。你用它来评估班级排名，并找出少有学生通关的练习。

## 前置条件

- 你拥有该课程，或你是管理员。参见[管理课程设置](03_Managing_Course_Settings.md)。
- 至少有一名学生完成了至少一个已分配靶场，这样看板才有数据可排序。

## 打开看板

看板位于课程详情视图中，而非 Instructor Panel。

1. 在左侧边栏中，选择 **Instructor Panel**。
2. 在 **My Courses** 标签页中，点击课程标题打开其详情页面。
3. 选择 **Scoreboard** 标签页。

**你应当看到：**一个排名表格，列出每名学生的 **Rank**、用户名、**Total Score**、**Labs Completed** 以及逐靶场得分。各行先按总分排序，再按已完成靶场数排序。

<figure markdown>

![按得分和已完成靶场数为学生排名的课程看板](img/course-scoreboard-instructor.png)

<figcaption>Scoreboard 标签页为已注册学生排名，并附逐靶场得分明细。</figcaption>
</figure>

## 阅读得分明细

每名学生的总分反映其在每个已完成靶场上获得的得分。一个靶场的得分会综合完成情况、提交尝试次数和打开的提示数量。关于精确模型，参见[评分系统说明](../06_Lab_Workflow_Reference/04_Scoring_System_Explained.md)。

要直接从看板查看评分规则，打开 **Scoring Guide** 开关。同一份指南也与课程的 Achievements 标签页共享。

!!! note
    看板不仅对你可见，对已注册学生同样可见。学生从课程详情视图看到相同的排名看板。

!!! tip
    如果你重置了某名学生的靶场后得分看起来不对，重置会移除该靶场的得分贡献并撤销课程范围的成就。参见[重置学生靶场](11_Resetting_a_Student_Lab.md)。
