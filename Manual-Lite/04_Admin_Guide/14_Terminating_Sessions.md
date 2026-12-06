# 终止会话

你可以停止单个正在运行的靶场会话、清除失去容器的会话，或从 Sessions 视图一次性停止所有会话。当靶场卡住、学生需要释放其唯一的活动名额，或你需要在维护前清理平台时，使用这些控件。

## 前置条件

- 一个已登录管理员面板的[管理员账户](../01_Getting_Started/05_Logging_In.md)。
- Sessions 视图中至少有一个会话。参见[监控活动会话](13_Monitoring_Active_Sessions.md)。

## 步骤

1. 在左侧边栏中点击 **Monitoring**，在 **Sessions** 子标签页上打开 `/admin?tab=monitoring`。
2. 找到你要操作的会话卡片。
3. 停止单个会话：点击其卡片上的 **Force Stop**。该操作会拆除该会话的容器并停止它。
4. 清除陈旧会话：当卡片显示陈旧警告时，点击 **Reset Stale**。确认提示会说明该会话已被标记为停止，以便学生启动新的靶场。
5. 停止全部：点击面板顶部的 **Terminate All**，一次性停止所有正在运行的会话。没有会话时该按钮被禁用。

**你应该看到：**目标卡片从 Active Sessions 列表中消失，或者使用 Terminate All 后所有卡片都被清空。该会话会带着已停止状态移入 Recent History 表格。

<figure markdown>

![带有 Force Stop 和 Terminate All 控件的 Sessions 子标签页](img/admin-monitoring-sessions.png)

<figcaption>Force Stop 结束单个会话；顶部的 Terminate All 结束所有正在运行的会话。</figcaption>
</figure>

这三种拆除操作的影响范围不同：

| 操作 | 何时使用 | 效果 |
| --- | --- | --- |
| Force Stop | 单个活动会话卡住或必须结束 | 拆除该会话的容器并将其标记为已停止 |
| Reset Stale | 数据库显示运行中但没有任何容器 | 只清除数据库记录，释放学生的活动名额 |
| Terminate All | 维护前清理平台 | 一次性停止所有正在运行的会话 |

!!! warning "Reset Stale 不会停止容器"
    Reset Stale 只清除没有容器的会话的数据库记录。如果容器仍在运行，请使用 Force Stop，它会将它们拆除。

!!! warning "清除历史具有破坏性"
    Recent History 下方的 **Clear History** 按钮会移除用于审计留存的会话历史记录。清除历史不影响 Activity Log。

正确提交 flag 会自动停止并拆除学生的靶场，因此手动终止适用于卡住或被弃置的会话。如果某个会话自行到期却没有被拆除，参见[会话意外过期](../07_Troubleshooting/07_Session_Expired_Unexpectedly.md)。
