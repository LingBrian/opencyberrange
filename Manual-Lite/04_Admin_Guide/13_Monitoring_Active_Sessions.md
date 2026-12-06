# 监控活动会话

Sessions 视图实时显示平台上每一个正在运行的靶场会话，包括其学生、练习、剩余时间、VPN 连接状况、RangeBox 状态和容器健康状况。你可以用它确认学生的靶场是否健康、发现陈旧或即将到期的会话，并进入单个会话的支持操作。

## 前置条件

- 一个已登录管理员面板的[管理员账户](../01_Getting_Started/05_Logging_In.md)。

## 步骤

1. 在左侧边栏中点击 **Monitoring**。面板会在 `/admin?tab=monitoring` 处打开，并默认选中 **Sessions** 子标签页。
2. 查看面板顶部的 **Active Sessions** 计数。每个正在运行的会话渲染为一张卡片。
3. 检查会话卡片。它会显示学生、练习名称、剩余时间、**VPN** 徽章（Connected、Disconnected、Not Registered 或 No Config）、容器列表以及 CPU 和 RAM 占用。
4. 随时点击顶部的 **Refresh** 拉取最新的健康快照。
5. 使用底部的 **Recent History** 表格查看过去的会话。用时间范围胶囊按钮（1h、6h、24h、7d、All 或 Custom）筛选。

**你应该看到：**每个正在运行的会话对应一张带实时状态徽章的卡片，下方还有一张近期会话历史表格。

<figure markdown>

![Monitoring Sessions 子标签页显示会话健康卡片](img/admin-monitoring-sessions.png)

<figcaption>Sessions 子标签页列出每个正在运行的会话及其 VPN、容器和资源状态，并附一张近期历史表格。</figcaption>
</figure>

每个会话卡片提供以下操作：

| 操作 | 作用 |
| --- | --- |
| Logs | 打开该会话的容器日志。 |
| Impersonate | 将你的 RangeBox 连接到学生的靶场网络（这是会话桥接，不是只读预览）。 |
| Reset Stale | 将陈旧会话标记为已停止，以便学生启动新的靶场。仅当会话陈旧时显示。 |
| Re-sync VPN | 重新注册学生的 VPN 对等端。仅当 VPN 已有配置但未连接时显示。 |
| Force Stop | 拆除该会话的容器并停止它。 |

!!! note "陈旧会话会被标记"
    数据库记录显示为运行中但没有任何容器的会话会被标记为陈旧并给出警告。用 **Reset Stale** 清除它，详见[终止会话](14_Terminating_Sessions.md)。

!!! note "诊断会话带有标签"
    Exercise Tester 为验证靶场而启动的会话带有 **Diagnostics** 标签，且不计入面向学生的统计。

!!! tip "隐私模式会遮蔽姓名"
    开启隐私模式后，User 列显示遮蔽后的姓名，因此即使有真实学生在线，你也可以安全地监控。

Sessions、VPN Peers 和 Activity Log 视图是 Monitoring 的子标签页。旧的 `?tab=sessions` 链接仍会解析到此视图。关于 VPN，参见[管理 VPN 对等端](16_Managing_VPN_Peers.md)。
