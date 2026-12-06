# 清理孤儿容器

孤儿容器是指仍在运行、但在数据库中没有匹配会话的靶场容器，通常出现在崩溃或拆除被中断之后。孤儿容器会占用磁盘、内存和网络资源，因此你要清除它们以保持主机整洁。平台将孤儿清理作为一项维护操作提供，并由孤儿清理端点支撑。

## 前置条件

- 一个已登录管理员面板的[管理员账户](../01_Getting_Started/05_Logging_In.md)。
- 没有合法会话正在启动中。先确认 Sessions 视图。参见[监控活动会话](13_Monitoring_Active_Sessions.md)。

## 什么是孤儿

下图对比了健康会话与孤儿容器。

```mermaid
flowchart TD
  subgraph Healthy [健康会话]
    A[数据库中的会话记录] --> B[正在运行的靶场容器]
  end
  subgraph Orphan [孤儿容器]
    C[无会话记录] --> D[靶场容器仍在运行]
  end
```

健康会话有一条指向正在运行容器的数据库记录。孤儿是陈旧会话的反面：容器继续运行，而它们的会话记录已经不存在。

## 如何清除孤儿

有两条途径可从管理员面板减少孤儿和未使用的容器资源：

1. 在 **Monitoring** 下打开 **Sessions** 视图，检查带有陈旧警告的卡片。对于记录存在但失去容器的会话，使用 **Reset Stale**。对于必须拆除容器的会话，使用 **Force Stop**。参见[终止会话](14_Terminating_Sessions.md)。
2. 打开 **Exercises** 标签页，点击面板顶部的 **Disk Management**。使用 **Prune Unused Images** 和 **Prune Build Cache** 回收被没有会话引用的容器和镜像占用的空间。参见[磁盘管理](24_Disk_Management.md)。

**你应该看到：**陈旧或卡住的卡片从 Sessions 视图中清除，并且 Disk Management 模态框在 prune 之后报告释放的空间。

!!! warning "不要在启动过程中清理"
    正在启动的靶场可能在其会话记录提交之前短暂地看起来像孤儿。在 prune 之前确认 Sessions 视图没有正在启动的靶场，以免移除学生即将使用的容器。

!!! note "孤儿与陈旧会话不同"
    陈旧会话有数据库记录但没有容器，用 Reset Stale 清除。孤儿有容器但没有记录，通过 Disk Management 中的 prune 未使用镜像和缓存来清除。

如果 prune 没有释放你预期的空间，请检查 [Disk Management](24_Disk_Management.md) 模态框。
