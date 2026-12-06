# 管理员面板概览

管理员面板是平台的操作员控制台。你打开它来审批账户、管理练习、监控实时靶场会话、管理 VPN 对等端并更改平台设置。当你以管理员身份管理靶场而不是以学生身份游玩时，就打开它。

!!! note "版本限制"
    OCR-Lite 运行在单个特权账户上，即同时拥有并管理课程的管理员，且一次最多五个活动课程。学生账户数量不限。归档一个课程以释放一个课程名额。

## 前置条件

- 一个拥有 admin 角色的账户。参见[登录](../01_Getting_Started/05_Logging_In.md)。

## 管理员面板所在的位置

通过 `/admin` 访问管理员面板。以管理员身份登录，然后打开左侧边栏的 **Admin** 分区。侧边栏提供六个管理员链接：**Users**、**Courses**、**Exercises**、**Monitoring**、**System** 和 **Settings**，外加一个外部 **Wiki** 链接。没有顶部导航栏；你在各区域之间通过侧边栏移动。

整个管理员面板是一个屏幕。每个侧边栏链接都会在 `/admin` 路由上设置一个 `?tab=` 值并切换主区域，因此 Users 是 `/admin?tab=users`，Monitoring 是 `/admin?tab=monitoring`，依此类推。本指南中的手册页面以任务为导向，因此其中若干页面描述的是同一标签页下的控件。

<figure markdown>

![管理员面板 Users 标签页，顶部有一排统计卡片，下方是用户表格](img/admin-panel-overview.png)

<figcaption>管理员面板打开时位于 Users 标签页，顶部横跨平台统计卡片，左侧边栏用于导航。</figcaption>
</figure>

## 统计卡片

面板顶部显示汇总平台状态的统计卡片：

| 卡片 | 显示内容 | 点击操作 |
| --- | --- | --- |
| System / Firewall / Security | 健康状态汇总；在健康状态加载完成前显示 "Checking..." | 打开 System Health |
| Pending | 等待审批的账户数量 | 打开 Pending 列表 |
| Locked | 已锁定账户的数量 | 打开 Users 标签页 |
| Active Exercises | 正在运行的靶场会话数量 | 打开 Monitoring |
| VPN Peers | 已注册的 WireGuard 对等端数量 | 打开 Monitoring |

Pending 卡片是进入待审批列表的唯一途径；侧边栏没有单独的链接指向它。参见[批准新用户](02_Approving_New_Users.md)。

## 标签页与子标签页映射

管理员面板把每项操作任务归入七个标签页。有些标签页包含子标签页或子视图；有一个会打开模态框。下面的映射显示本指南所涵盖的每项任务位于哪个标签页。

```mermaid
flowchart TD
  A[管理员面板 /admin] --> U[Users 标签页]
  A --> P[Pending 列表]
  A --> E[Exercises 标签页]
  A --> M[Monitoring 标签页]
  A --> C[Courses 标签页]
  A --> SET[Settings 标签页]
  A --> SYS[System 标签页]

  U --> U1[创建、编辑、解锁、禁用、删除用户]
  P --> P1[批准或拒绝注册]
  E --> E1[管理练习]
  E --> E2[Tracks and Levels]
  E --> E3[Workbook]
  E --> E4[磁盘管理模态框]
  M --> M1[Sessions]
  M --> M2[VPN Peers]
  M --> M3[活动日志]
  SET --> S1[General, Security, Labs, VPN]
  SYS --> SY1[健康状态与备份]
```

## 旧版深层链接

较早的书签仍然可用。以下查询值会重定向到当前位置：

| 旧链接 | 解析到 |
| --- | --- |
| `?tab=sessions` | Monitoring，Sessions 子标签页 |
| `?tab=vpn` | Monitoring，VPN Peers 子标签页 |
| `?tab=activity` | Monitoring，Activity Log 子标签页 |
| `?tab=labs` | Exercises，manage 视图 |
| `?tab=curriculum` | Exercises，Tracks and Levels 视图 |

!!! note "隐私模式会遮蔽身份"
    Privacy Mode 是教师和管理员侧边栏中的一个可选开关，默认关闭。打开它可在 Users 表格以及任何名册、会话或活动视图中遮蔽用户名和邮箱，这样即使存在真实账户，你也可以在课堂上分享面板。

!!! tip "健康卡片显示 Checking..."
    显示 "Checking..." 的健康卡片尚未完成首次轮询。稍等片刻，或直接从卡片打开 System Health。
