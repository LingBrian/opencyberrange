# 靶场生命周期概览

靶场会话是练习背后的运行环境：承载你所攻击目标的 Docker 网络与容器。生命周期描述了该会话在你启动练习时如何诞生、在你工作期间如何存活，以及在你完成、停止或用尽时间时如何结束。当你想了解平台在 Start 与 Stop 按钮背后做了什么时，请阅读本页。

## 前置条件

- [启动靶场](../02_Student_Guide/04_Launching_a_Lab.md)
- [通过 VPN 连接](../02_Student_Guide/05_Connecting_via_VPN.md)

## 一次一个会话

你只能有一个活动靶场会话。如果你在会话已处于 starting 或 running 时尝试启动第二个练习，平台会以“You already have an active lab session. Please stop it first.”拒绝。在启动另一个之前，先停止当前靶场。

## 正常路径

启动练习会创建一个标记为 `starting` 的会话，然后平台构建 Docker 网络与容器。环境就绪后，会话翻转为 `running`，并分配一个目标子网。你持续工作，直到提交正确的 Flag 或点击 Stop Exercise，此时会话被置为 `stopped`，环境在后台拆除。

下面的状态机展示了会话从启动到各结束状态的迁移。

```mermaid
stateDiagram-v2
    [*] --> starting: 开始练习
    starting --> running: 环境构建完成
    starting --> error: 构建失败
    running --> stopped: 停止练习或正确 Flag
    running --> expired: 达到时间限制
    running --> error: 运行时故障
    stopped --> [*]
    expired --> [*]
    error --> [*]
```

## 提交正确 Flag 时会发生什么

正确 Flag 会完成靶场并自动停止会话。平台记录完成情况，将会话置为 `stopped`，并在后台拆除环境。你在提交正确 Flag 后不会得到单独的“继续探索”窗口，因此请在提交前保存你仍需要的任何内容。参见 [Flag 格式与提交规则](03_Flag_Format_and_Submission_Rules.md)。

## 过期会话如何清理

后台循环大约每两分钟运行一次。循环找出时钟已超过其到期时间的会话，拆除其环境，并将它们标记为 `expired`。由于清扫是周期性的，过期会话在环境真正被销毁前可能滞留最多约两分钟。

下面的序列展示了清扫过程拆除一个过期会话。

```mermaid
sequenceDiagram
    participant Loop as 清理循环
    participant DB as 会话存储
    participant Docker as 靶场环境
    Loop->>DB: 查找超过到期时间的运行中会话
    DB-->>Loop: 过期会话列表
    Loop->>Docker: 销毁靶场环境
    Loop->>DB: 设置状态为 expired，设置 stopped_at
```

!!! note
    会话状态存于数据库，而不在任何单个服务器进程中，因此无论哪个后端工作进程响应你的请求，你看到的状态都是一致的。

!!! warning
    处于 `starting` 超过五分钟的会话会被清理循环强制标记为 `error`。如果你的启动挂起，参见[靶场启动失败](../07_Troubleshooting/03_Lab_Fails_to_Start.md)。

## 相关页面

- [靶场状态说明](06_Lab_Statuses_Explained.md)
- [时间限制与到期](05_Time_Limits_and_Expiration.md)
- [停止靶场](../02_Student_Guide/10_Stopping_a_Lab.md)
