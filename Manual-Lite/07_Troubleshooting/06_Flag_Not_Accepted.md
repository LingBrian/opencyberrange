# Flag 未被接受

当你提交 Flag 而平台拒绝它时，请使用本页。Submit Flag 表单会在去除两端空白后把你的输入与存储的答案比较，且比较区分大小写。最常见的原因是大小写不匹配，或复制粘贴时带入了杂散字符。下表涵盖各种拒绝情形。

## 前置条件

- 一个正在运行、且显示 Submit Flag 表单的靶场。参见[提交 Flag](../02_Student_Guide/07_Submitting_Flags.md)。
- 预期的 Flag 格式。参见[Flag 格式与提交规则](../06_Lab_Workflow_Reference/03_Flag_Format_and_Submission_Rules.md)。

## 提交如何被校验

Submit Flag 表单位于 Active Lab 面板中，占位符为 `OCR{your_flag_here}`。提交时，平台会去除前导和尾随空白，然后把你的 Flag 与存储的值比较。比较保留大小写，因此 `OCR{Abc}` 与 `OCR{abc}` 是不同的 Flag。

## 症状、原因与修复

| 症状 | 原因 | 修复 |
| --- | --- | --- |
| 看起来正确的 Flag 被拒绝 | 大小写不匹配；比较区分大小写 | 按靶场给出的确切大小写重新提交 |
| 复制粘贴后 Flag 被拒绝 | 隐藏字符或多余空格被一并带了进来 | 重新手动输入 Flag，或粘贴后删除任何尾随空格 |
| Flag 被拒绝，而且你的花括号用错了 | 格式是 `OCR{...}`，内部为小写字母、数字和下划线 | 完全匹配该格式，包括 `OCR{` 前缀和结尾花括号 |
| “Flag is required” | 提交时该字段为空 | 提交前先输入 Flag |
| “Too many attempts. Please wait 60 seconds.” | 该靶场在一分钟内提交超过 10 次 | 等待 60 秒，然后再次提交 |
| “You have already completed this lab!” | 该靶场已经完成 | 无需操作；完成记录已保存，靶场会在后台停止 |
| 来自另一个靶场的 Flag 被拒绝 | 每个 Flag 对其靶场唯一 | 提交你正在其中工作的那个靶场的 Flag |

!!! warning
    Flag 匹配区分大小写。Flag 周围的空白会为你去除，但花括号内的字母必须完全一致。放错位置的一个大写字母就会导致拒绝。

!!! note
    有些靶场会交给你一个编码后的值，例如 Base64 或十六进制，你必须先把它解码成 `OCR{...}` 形式再提交。解码是这些特定靶场的一部分，而不是平台行为；平台始终期望最终解码后的 Flag。

!!! tip
    正确的 Flag 会自动停止并拆除靶场，因此只有在你准备好结束会话时才提交它。

## Flag 校验流程

下图展示了提交的 Flag 如何被检查。

```mermaid
flowchart TD
  A[提交 Flag] --> B{字段为空}
  B -- 是 --> C[Flag is required]
  B -- 否 --> D{在速率限制之内}
  D -- 否 --> E[Too many attempts wait 60 seconds]
  D -- 是 --> F{已完成}
  F -- 是 --> G[You have already completed this lab]
  F -- 否 --> H[去除空白后按大小写敏感比较]
  H --> I{与存储的 Flag 匹配}
  I -- 否 --> J[被拒绝]
  I -- 是 --> K[记录完成并停止靶场]
```

## 相关页面

- [提交 Flag](../02_Student_Guide/07_Submitting_Flags.md)
- [Flag 格式与提交规则](../06_Lab_Workflow_Reference/03_Flag_Format_and_Submission_Rules.md)
- [评分系统说明](../06_Lab_Workflow_Reference/04_Scoring_System_Explained.md)
