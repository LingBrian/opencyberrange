# 会话意外过期

当靶场在你预期之前就被拆除，或当你想让某个靶场继续保持运行时，请使用本页。Docker 靶场会话从启动起运行 2 小时，你可以用 **“+1 Hour”** 按钮增加时间，而已接受的 Flag 即使在会话结束后也会永久记录。下表说明了计时方式，以及过期之后什么会被保留。

## 前置条件

- 一个正在运行、且 Active Lab 面板中可见计时器的靶场。参见[延长靶场会话](../02_Student_Guide/09_Extending_a_Lab_Session.md)。
- 会话计时规则。参见[时间限制与到期](../06_Lab_Workflow_Reference/05_Time_Limits_and_Expiration.md)。

## 会话计时如何运作

Docker 靶场会话启动时有 2 小时的生命周期。Active Lab 面板显示剩余时间、用于增加一小时的 **“+1 Hour”** 按钮，以及用于提前结束会话的 **“Stop Exercise”** 按钮。后台清理循环每 120 秒运行一次；当它发现已过期的会话时，会停止容器并把该会话标记为 expired。

## 症状、原因与修复

| 症状 | 原因 | 修复 |
| --- | --- | --- |
| 靶场在大约 2 小时后消失 | 2 小时生命周期耗尽，清理器将它拆除 | 再次启动靶场；已接受的 Flag 仍保留记录 |
| 会话在计时器到点后一两分钟才过期 | 清理器每 120 秒轮询一次，因此拆除可能滞后于截止时间 | 预期行为；不要指望在零秒时立即拆除，也不要依赖这段滞后来完成工作 |
| 你在容器内的工作丢失了 | 容器状态不会跨过期保留 | 只有已接受的 Flag 会持久保存；请重做工作，或在时间耗尽前提交 Flag |
| 你加了时间，但它仍然过期了 | 延长操作应用得太晚，或靶场已被清理 | 在计时器接近零之前尽早加时间，因为一旦过期，容器就不在了 |
| 靶场显示 stopped，而不是 expired | 管理员停止了该会话 | 手动停止设置的是 stopped 状态，而不是 expired |

!!! warning
    会话结束时，靶场容器内的工作会丢失。只有你提交且平台接受的 Flag 会被保留，因为完成记录会在提交时写入一份单独的永久记录。

!!! tip
    **“+1 Hour”** 按钮在任何剩余时间下都可用；没有最低剩余时间限制。请尽早延长，而不是等到最后一分钟，因为一旦会话过期，容器就无法恢复。

## 会话过期生命周期

下图展示了运行中的会话如何到达 expired 状态，以及什么会被保留。

```mermaid
stateDiagram-v2
  [*] --> Running
  Running --> Running: 加 1 小时延长截止时间
  Running --> Completed: Flag 被接受
  Completed --> [*]: 完成记录永久保存
  Running --> PastDeadline: 达到 2 小时截止时间
  PastDeadline --> Expired: 清理器在 120 秒内处理
  Running --> Stopped: 管理员停止会话
  Expired --> [*]
  Stopped --> [*]
```

## 相关页面

- [延长靶场会话](../02_Student_Guide/09_Extending_a_Lab_Session.md)
- [时间限制与到期](../06_Lab_Workflow_Reference/05_Time_Limits_and_Expiration.md)
- [靶场状态说明](../06_Lab_Workflow_Reference/06_Lab_Statuses_Explained.md)
