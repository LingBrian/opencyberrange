# 课程评估

课程评估（Course Assessments）是收纳所有没有赛道或关卡的靶场的分组。你可以用 Categorize Exercise 操作把靶场放入这个分类，或将其归档到真正的赛道和关卡下。位于 Course Assessments 中的靶场仍会向已注册学生显示，以便他们能够打开。

## 前置条件

- 你是教师或管理员。
- 你想分类的靶场已存在于 Exercises 目录中。

## 靶场如何分组

每个靶场都会根据其是否有关卡而被放入某个分组。下面的流程图展示平台如何决定靶场出现在哪里。

```mermaid
flowchart TD
    A[靶场] --> B{有关卡吗？}
    B -- 是 --> C[显示在其赛道和关卡下]
    B -- 否 --> D[显示在课程评估下]
```

没有关卡的靶场会落入 **Course Assessments** 分组，其关卡名显示为 Assessments。仅课程内可见的靶场也会落在这里，并且仍会出现在课程视图中，以便已注册学生能够打开它们，尽管它们对主练习列表保持隐藏。

## 将靶场移入或移出课程评估

1. 在左侧边栏中，选择 **Instructor Panel**。
2. 打开 **Exercises** 标签页。
3. 找到该靶场并打开其 **Categorize Exercise** 操作。
4. 选择目标位置：
   - 选择某个赛道和关卡，将靶场归档到那里。
   - 选择 **Course Assessments (no track)** 以清除关卡并将其放入该分类。
5. 保存更改。

**你应当看到：**靶场移动到所选分组。将其归档到某个关卡下会按该赛道和关卡列出它；选择 Course Assessments 会移除关卡并将其归入 Assessments 分组。

<figure markdown>

![课程管理器 Exercises 子标签页，已分配的练习按赛道和关卡分组](img/course-exercises.png)

<figcaption>Exercises 标签页按赛道和关卡对已分配的靶场分组，无关卡的靶场汇集在课程评估下。</figcaption>
</figure>

## Categorize 行为

| Categorize 选择 | 对靶场的影响 |
|-------------------|-------------------|
| 某个特定赛道和关卡 | 靶场列在该赛道和关卡下 |
| Course Assessments (no track) | 靶场的关卡被清除，并归入 Assessments 分组 |

!!! note
    Categorize 是唯一可以设置或清除靶场关卡的地方。靶场本身没有单独的关卡字段。

!!! tip
    对于一次性的测验、结业项目或不属于结构化赛道的课程专用靶场，可使用 Course Assessments。已注册学生仍可从课程视图访问它们。
