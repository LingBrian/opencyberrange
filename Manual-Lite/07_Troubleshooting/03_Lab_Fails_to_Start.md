# 靶场启动失败

当 **“Launch”** 无法把靶场带到运行状态时，请使用本页。靶场可能停留在 starting 状态，可能因为已有另一个会话处于活动状态而拒绝启动，也可能因错误而失败。下面的原因与修复为每种结果分别给出了恢复步骤。

## 前置条件

- 你已登录，并且正在查看赛道或课程的练习页面。参见[启动靶场](../02_Student_Guide/04_Launching_a_Lab.md)。
- 你了解靶场生命周期。参见[靶场生命周期概览](../06_Lab_Workflow_Reference/01_Lab_Lifecycle_Overview.md)。

## 一次启动如何进行

当你选择 **“Launch”** 时，平台会创建一个处于 starting 状态的会话，构建网络与容器，然后把会话移到 running。同一时间只允许一个活动靶场会话。

## 症状、原因与修复

| 症状 | 原因 | 修复 |
| --- | --- | --- |
| “You already have an active lab session. Please stop it first.” | 你的账户下已经有一个靶场在运行 | 用 **“Stop Exercise”** 停止正在运行的靶场，然后启动新的靶场 |
| 在 starting 状态停留一两分钟 | 容器镜像正在首次拉取或构建 | 等待；大型镜像的首次构建很慢，之后的启动会复用缓存镜像 |
| “Failed to start lab environment. Please try again or contact an administrator.” | 启动过程抛出错误，会话被置为 error 状态 | 选择 **“Stop Exercise”** 清除它，然后再次启动；如果反复出现，请联系管理员 |
| 靶场会话停留在 error 状态 | 之前的一次启动失败了 | 停止出错的会话，然后重新启动 |
| 靶场启动了，但缺少浏览器中的 RangeBox | RangeBox 容量已耗尽 | 靶场仍在运行；RangeBox 会被静默禁用，你改用 VPN 连接。参见[通过 VPN 连接](../02_Student_Guide/05_Connecting_via_VPN.md) |

!!! note
    RangeBox 容量不足不会让靶场失败。平台会为该会话禁用 RangeBox，靶场继续运行，因此如果浏览器内的桌面没有出现，请通过 VPN 连接。

!!! warning
    只允许一个活动会话。如果你在一个靶场运行时尝试启动第二个靶场，平台会以活动会话的消息拒绝它，而不是把两者都启动。

## 靶场启动决策流程

下图展示了启动如何归结为 running、error 或被拒绝。

```mermaid
flowchart TD
  A[选择 Launch] --> B{已存在活动会话}
  B -- 是 --> C[被拒绝：请先停止它]
  B -- 否 --> D[创建会话：starting]
  D --> E[构建网络与容器]
  E --> F{启动成功}
  F -- 否 --> G[状态 error：请重试]
  F -- 是 --> H[状态 running]
```

## 相关页面

- [启动靶场](../02_Student_Guide/04_Launching_a_Lab.md)
- [靶场状态说明](../06_Lab_Workflow_Reference/06_Lab_Statuses_Explained.md)
- [停止靶场](../02_Student_Guide/10_Stopping_a_Lab.md)
