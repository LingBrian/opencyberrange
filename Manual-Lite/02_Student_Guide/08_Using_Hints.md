# 使用提示

提示会在你卡住时为你提供分级的帮助。“Hints” 分区位于 Active Lab 面板中。提示按计时器解锁，计时与你靶场启动的时刻挂钩，而请求一个提示会消耗你的得分与成就，因此请在你确实停滞时才使用。

## 前置条件

- 一个正在运行的靶场。参见[在靶场内工作](06_Working_Inside_a_Lab.md)。

## 请求提示

1. 在 Active Lab 面板中，找到 **Hints** 分区。其标题显示为 “Hints (X/Y used)”。
2. 点击 **“Request Hint”**。
3. 阅读已揭示的提示；如果下一个提示尚未解锁，则阅读倒计时。
4. 按提示等待计时器，然后再次请求。

<figure markdown>

![Active Lab 面板的 Hints 分区，显示已用计数和 Request Hint 按钮](img/hints.png)

<figcaption>Hints 分区显示你已使用多少提示，以及一个 Request Hint 按钮。</figcaption>
</figure>

**你应当看到：**按钮下方显示一条已揭示的提示，或显示诸如 “First hint unlocks in N minutes” 的消息和倒计时，此时按钮被禁用，直到下一个提示可用。

## 时间门控如何运作

每个提示都有一个解锁时间，从你的靶场启动时算起。平台只有在经过足够分钟数之后才释放提示。在那之前，按钮显示倒计时并保持禁用。时钟从你首次与靶场的提示或 Flag 交互时开始。

## 提示的代价

使用提示会改变你的评分以及你可以获得的成就。在请求之前，请权衡下表。

| 结果 | 使用提示的影响 |
|---------|------------------------|
| Self-Reliant 成就 | 丧失；该成就要求在不使用提示的情况下解题 |
| 课程得分 | 降低；该靶场的 25 分无提示奖励会丢失 |
| 靶场完成 | 不受影响；你仍然可以完成靶场 |

## 说明与边缘情况

!!! warning "提示会丧失无提示奖励"
    即使只请求一个提示，也会让你失去该靶场的 Self-Reliant 成就，以及课程中的无提示得分奖励。请先尝试工作簿和你自己的枚举。参见[成就与徽章](15_Achievements_and_Badges.md)和[评分系统说明](../06_Lab_Workflow_Reference/04_Scoring_System_Explained.md)。

!!! note "有些靶场没有提示"
    没有编写提示的靶场会显示 “No hints available for this exercise”。请转而依赖工作簿和场景。

如果 Request Hint 按钮保持禁用的时间超过倒计时所示，请确认你的靶场仍在运行。参见[靶场状态说明](../06_Lab_Workflow_Reference/06_Lab_Statuses_Explained.md)。
