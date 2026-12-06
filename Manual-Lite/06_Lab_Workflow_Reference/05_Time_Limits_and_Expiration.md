# 时间限制与到期

靶场会话按计时运行。标准 Docker 靶场给你两小时，你可以在会话运行时用按钮增加时间，而过期的会话会被自动拆除。阅读本页以了解计时规则以及如何延长会话。

## 前置条件

- [启动靶场](../02_Student_Guide/04_Launching_a_Lab.md)
- [延长靶场会话](../02_Student_Guide/09_Extending_a_Lab_Session.md)

## 默认时钟

Docker 靶场启动时带有两小时时钟。活动靶场面板显示一个倒计时。当剩余时间少于十分钟时，计时器会切换为警告样式，让你有明确的提示去延长或收尾。

## 延长 Docker 靶场

在会话运行期间，点击“+1 Hour”按钮可恰好增加一小时。随着时钟减少，你可以再次点击它；标准 Docker 靶场对延长次数没有固定上限。

下面的时间线展示了默认时钟、警告提示和延长操作。

```mermaid
flowchart LR
    A[开始：2 小时时钟] --> B[工作]
    B --> C[不足 10 分钟时警告]
    C --> D[点击 +1 Hour]
    D --> B
    C --> E[时钟归零]
    E --> F[到期清扫拆除]
```

!!! note
    “+1 Hour”按钮仅在会话状态为 `running` 时有效。仍处于 `starting` 的会话如果你尝试延长，会返回“No active lab session found”。

## 到期如何强制执行

后台循环大约每两分钟运行一次。当循环发现某个会话超过其时钟时，它会销毁环境并将该会话标记为 `expired`。由于清扫是周期性的，拆除在时钟归零后可能滞后最多约两分钟。

!!! warning
    过期会话无法恢复。如果你的工作依赖于靶场内的某个结果，请在计时器耗尽前保存或复制它。参见[会话意外过期](../07_Troubleshooting/07_Session_Expired_Unexpectedly.md)。

## 相关页面

- [靶场生命周期概览](01_Lab_Lifecycle_Overview.md)
- [靶场状态说明](06_Lab_Statuses_Explained.md)
