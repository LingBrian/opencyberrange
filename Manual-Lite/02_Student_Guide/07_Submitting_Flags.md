# 提交 Flag

提交正确的 Flag 是你完成靶场的方式。“Submit Flag” 表单位于 Active Lab 面板中。正确的答案会将靶场标记为完成并拆除环境，因此请只在准备好结束时提交。

## 前置条件

- 一个正在运行的靶场，以及你已找回的 Flag。参见[在靶场内工作](06_Working_Inside_a_Lab.md)。

## 提交 Flag

1. 在 Active Lab 面板中，找到 **Submit Flag** 表单。输入框显示占位符 `OCR{your_flag_here}`。
2. 按你找到 Flag 时的原样粘贴它。
3. 点击 **“Submit”**，或按 Enter。平台检查期间，按钮显示 “Checking...”。
4. 阅读表单下方的结果消息。

<figure markdown>

![Active Lab 面板中的 Submit Flag 表单，含 OCR Flag 输入框和 Submit 按钮](img/submit-flag.png)

<figcaption>Submit Flag 表单是 Active Lab 面板的一部分，位于场景与网络详情下方。</figcaption>
</figure>

**你应当看到：**Flag 正确时显示一条绿色成功消息，随后面板会在几秒后自行关闭，因为环境已被拆除。Flag 错误时显示一条红色消息，靶场继续运行。

## Flag 格式与匹配规则

平台精确匹配 Flag。请记住以下规则。

| 规则 | 详情 |
|------|--------|
| 格式 | Flag 形如 `OCR{...}`，其中内部是小写字母、数字和下划线 |
| 大小写 | 匹配区分大小写；请按找到的原样输入 Flag |
| 空白 | 平台会为你去除首尾空格 |
| 速率限制 | 每个靶场每分钟约 10 次提交 |
| 冷却消息 | 提交过快时显示 “Too many attempts. Please wait 60 seconds.” |
| 已完成 | 重新提交已完成的靶场会返回 “You have already completed this lab#” |

## 正确的 Flag 会做什么

下图突出显示正确的 Flag 所触发的状态转换。

```mermaid
stateDiagram-v2
    [*] --> Running
    Running --> Checking: 提交 Flag
    Checking --> Running: Flag 错误
    Checking --> Completed: Flag 正确
    Completed --> [*]: 环境已拆除
```

## 提交前请阅读

!!! warning "正确的 Flag 会销毁你的环境"
    提交正确的 Flag 会自动停止靶场并拆除环境。你会丢失靶场内遗留的任何 shell、文件或笔记。请在提交前保存所需的一切。

!!! note "停止并不等于完成"
    只有正确的 Flag 才将靶场标记为完成并解锁下一个。停止靶场会在没有得分的情况下结束会话。参见[停止靶场](10_Stopping_a_Lab.md)。

如果你确信正确的 Flag 被拒绝，请先检查格式与大小写，然后参见 [Flag 未被接受](../07_Troubleshooting/06_Flag_Not_Accepted.md)。完整规则参见 [Flag 格式与提交规则](../06_Lab_Workflow_Reference/03_Flag_Format_and_Submission_Rules.md)。
