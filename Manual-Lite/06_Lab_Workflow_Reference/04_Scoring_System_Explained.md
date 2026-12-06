# 评分系统说明

平台以完成情况和进度来衡量你的工作，而不是一个数字总分。完成一个练习会将其标记为已完成，你的进度是你已完成的练习所占的份额，课程玩法还能赢得成就。阅读本页以确切了解什么会计入、什么不会，以及成就从何而来。

## 前置条件

- [跟踪你的进度](../02_Student_Guide/11_Tracking_Your_Progress.md)
- [Flag 格式与提交规则](03_Flag_Format_and_Submission_Rules.md)

## 没有分数

平台不会给靶场分配数字分值，也不会按分数给你排名。完成是二元的：一个靶场要么已完成，要么未完成。靶场的难度标签（beginner、intermediate、advanced、expert）描述的是练习本身；它不是分数乘数。

## 完成记录了什么

当你提交正确的 Flag 时，一个靶场才算已完成。随完成情况一起，平台会记录该靶场的元数据：尝试次数、使用的提示和时间花费。这些元数据描述你是如何解决靶场的；它不会增加或减少任何分数。

下面的模型展示了正确 Flag 产生完成记录并供给你的进度百分比。

```mermaid
flowchart LR
    A[正确 Flag] --> B[记录完成]
    B --> C[尝试次数、提示、时间]
    B --> D[进度百分比]
    D --> E["已完成 / 可见靶场"]
```

## 进度如何计算

你的进度是已完成靶场数除以对你可见的靶场数，以四舍五入的百分比表示。学生仪表盘显示你的总体进度和最近的完成情况，每个赛道页面显示该赛道的 Completed 计数。参见[学生仪表盘](../02_Student_Guide/01_Student_Dashboard.md)。

## 成就是课程范围内的

成就是最接近分数的东西，它们只存在于课程内部。当你在课程中提交正确的 Flag 后，后台检查会授予你赢得的任何成就。成就类型包括 first blood（首杀）、no hints（无提示）、perfectionist（完美主义）、speed demon（速度恶魔）与 streak（连续）。

下面的流程展示了正确 Flag 之后运行的成就检查。

```mermaid
flowchart TD
    A[课程中的正确 Flag] --> B[后台成就检查]
    B --> C{条件满足?}
    C -->|是| D[授予课程成就]
    C -->|否| E[不授予]
```

!!! warning
    成就需要课程。在任何课程之外玩公开赛道不会赢得任何成就，即使是一次完美的无提示通关。

!!! note
    成就与徽章是同一回事：在你的课程视图中显示的课程范围图标。平台范围内没有全局徽章墙。

## 相关页面

- [成就与徽章](../02_Student_Guide/15_Achievements_and_Badges.md)
- [查看看板](../02_Student_Guide/14_Viewing_the_Scoreboard.md)
- [课程靶场与作业](../02_Student_Guide/13_Course_Labs_and_Assignments.md)
