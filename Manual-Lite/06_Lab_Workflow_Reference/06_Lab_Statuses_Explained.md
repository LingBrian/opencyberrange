# 靶场状态说明

平台用听起来相似的标签跟踪两件不同的事：正在运行的会话的状态，以及赛道页面上靶场行的状态。会话状态描述的是真实环境；行状态描述的是靶场相对于你进度的状态。当某个状态词不清楚，或当一个靶场显示为已完成却没有任何东西在运行时，请阅读本页。

## 前置条件

- [靶场生命周期概览](01_Lab_Lifecycle_Overview.md)
- [浏览练习](../02_Student_Guide/02_Browsing_Exercises.md)

## 五种会话状态

一个靶场会话恰好携带五种状态之一。下表列出了每一种及其含义。

| 会话状态 | 含义 |
|----------------|---------|
| starting | 环境正在构建；尚不可达 |
| running | 环境已就绪，你可以在其中工作 |
| stopped | 你停止了它，或正确 Flag 自动停止了它 |
| expired | 时钟耗尽，清理循环将其拆除 |
| error | 构建失败，或卡住的启动被强制清除 |

## 赛道行状态

赛道页面将每个靶场显示为一行，并带有它自己的状态。行状态描述的是靶场相对于你进度的状态，而不是一个实时环境。

下面的赛道页面展示了处于几种不同状态的靶场行。

<figure markdown>

![展示已完成、当前、可用和已锁定状态靶场卡片的赛道页面](img/lab-statuses.png)

<figcaption>一个带有各种状态靶场行的赛道页面，包括已完成条、当前靶场和一个已锁定的练习。</figcaption>
</figure>

| 行状态 | 含义 |
|-----------|---------|
| Completed | 你为该靶场提交了正确的 Flag |
| Active | 该靶场的会话当前正打开着 |
| Current | 你在该赛道中接下来应该做的靶场 |
| Locked | 前置条件尚未满足 |
| Available | 已解锁但尚未启动 |

## 两层如何关联

会话状态和行状态不是同一份列表。下面的映射展示了会话状态在何处表现为行状态。

```mermaid
flowchart TD
    S1[starting] --> A[Active]
    S2[running] --> A
    S3[stopped] --> C{已提交 Flag?}
    S4[expired] --> C
    S5[error] --> V[Available]
    C -->|是| D[Completed]
    C -->|否| V
```

!!! note
    一个靶场可以在完全没有会话的情况下显示为 Completed。行状态在环境早已消失之后仍记得你的正确 Flag。

!!! warning
    不要过度解读 stopped 与 expired 之间的差异。Stopped 意味着你或正确 Flag 结束了会话；expired 意味着两小时时钟耗尽，清理循环杀掉了它。两个结束状态都不会留下运行中的环境。参见[会话意外过期](../07_Troubleshooting/07_Session_Expired_Unexpectedly.md)。

## 相关页面

- [前置条件解锁的工作方式](02_How_Prerequisite_Unlocking_Works.md)
- [时间限制与到期](05_Time_Limits_and_Expiration.md)
- [靶场启动失败](../07_Troubleshooting/03_Lab_Fails_to_Start.md)
