# Flag 格式与提交规则

Flag 是你解决练习的证明。你在靶场目标内部找到它，把它粘贴到 Submit Flag 框中，平台会检查它。阅读本页以了解确切的 Flag 格式、检查如何工作，以及约束你可以多久提交一次的规则。

## 前置条件

- [在靶场内部工作](../02_Student_Guide/06_Working_Inside_a_Lab.md)
- [提交 Flag](../02_Student_Guide/07_Submitting_Flags.md)

## Flag 格式

每个 Flag 都有相同的形状：字面文本 `OCR`、一个左花括号、一个 token 和一个右花括号，例如 `OCR{...}`。该 token 只允许小写字母、数字和下划线。完整模式为 `^OCR{[a-z0-9_]+}$`。

下面的结构图展示了 Flag 的各个部分。

```mermaid
flowchart LR
    A["OCR{"] --> B["[a-z0-9_]+"]
    B --> C["}"]
    A:::lit
    C:::lit
    classDef lit fill:#eef,stroke:#557
```

## 提交规则

下表列出了平台对一次提交所应用的规则。

| 规则 | 行为 |
|------|----------|
| 格式 | 必须匹配 `OCR{...}`，token 由小写字母、数字和下划线组成 |
| 大小写 | 区分大小写；严格按靶场输出的 Flag 提交 |
| 空白 | 检查前会去除前导和尾随空白 |
| 空输入 | 返回“Flag is required” |
| 速率限制 | 提交过快会返回“Too many attempts. Please wait 60 seconds.” |
| 正确 Flag | 记录完成并自动停止正在运行的会话 |
| 已完成 | 返回“You have already completed this lab!”并仍然停止任何正在运行的会话 |

## 检查如何工作

当你提交时，平台会去除空白、对你的输入做哈希，并使用恒定时间比较将哈希与存储的 Flag 哈希进行对比。匹配时，它会写入一条完成记录，记录你的尝试次数、使用的提示和时间花费，然后自动停止会话。顺序赛道中的下一个练习会在正确 Flag 之后解锁。

下面的决策流程展示了提交所走的路径。

```mermaid
flowchart TD
    A[点击 Submit] --> B{已完成?}
    B -->|是| M[已完成消息]
    B -->|否| C{速率受限?}
    C -->|是| R[等待 60 秒消息]
    C -->|否| D{Flag 为空?}
    D -->|是| E[需要 Flag]
    D -->|否| F{哈希匹配?}
    F -->|是| G[写入完成、自动停止、解锁下一个]
    F -->|否| H[记录失败尝试]
```

!!! warning
    token 内的大写字母或特殊字符会使 Flag 无效。请按目标打印的原样复制 Flag；不要重新键入。

!!! tip
    如果你确信正确的 Flag 被拒绝，请检查是否有尾随换行或复制来的空格，然后确认大小写。参见 [Flag 未被接受](../07_Troubleshooting/06_Flag_Not_Accepted.md)。

## 相关页面

- [靶场生命周期概览](01_Lab_Lifecycle_Overview.md)
- [评分系统说明](04_Scoring_System_Explained.md)
