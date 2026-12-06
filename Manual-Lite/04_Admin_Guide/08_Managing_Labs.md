# 管理靶场

Exercises 标签页是你浏览、筛选并对平台上每个靶场进行操作的地方。你在这里找到练习、更改其可见性、运行快速测试、清除缓存的镜像，或打开它进行编辑。平台将每个靶场称为 Exercise。

## 前置条件

- 一个管理员账户。参见[管理员面板概览](01_Admin_Panel_Overview.md)。

## 打开 Exercises 标签页

1. 打开管理员面板，点击侧边栏中的 **Exercises**。路由为 `/admin?tab=exercises`。

**你应该看到：**Exercises 面板，包含左侧边栏（Topics、Status、Management）、顶部按钮和练习表格。

<figure markdown>

![带靶场表格和 Topics、Status、Management 侧边栏的 Exercises 管理标签页](img/admin-exercises.png)

<figcaption>Exercises 标签页列出每个练习，左侧边栏提供按主题、状态和管理视图的浏览。</figcaption>
</figure>

## 顶部按钮

| 按钮 | 操作 |
| --- | --- |
| Disk Management | 打开 Docker 镜像与构建缓存模态框 |
| Scan for Exercises | 运行靶场发现，以获取新增或变更的靶场定义 |
| + Create Exercise | 打开模态框以定义新练习 |

## 筛选并查找练习

左侧边栏可缩小列表范围：

- **Topics** 按赛道筛选，或显示 **All Exercises**。
- **Status** 按 Enabled 或 Disabled 筛选，或显示 All。
- **Management** 切换到 **Tracks & Levels** 和 **Workbook** 视图。

表格上方的筛选栏提供搜索框、难度筛选、讲师筛选和可见性筛选。

## 每行操作

每个练习行都带有以下操作：

| 操作 | 效果 |
| --- | --- |
| Edit exercise（铅笔） | 打开 Edit Exercise 模态框。参见[编辑靶场元数据](10_Editing_Lab_Metadata.md) |
| Delete cached Docker images（垃圾桶） | 清除缓存的镜像，以便下次启动时重新构建 |
| Disable/Enable 切换开关（眼睛图标） | 打开或关闭练习。参见[启用和禁用靶场](09_Enabling_and_Disabling_Labs.md) |

每行中的 Visibility 选择框可设置为 Public、Course、Pending 或 Draft。

```mermaid
flowchart LR
  S[Exercises 标签页] --> T[选择赛道或 All]
  T --> F[筛选和搜索]
  F --> A[对某行执行操作]
  A --> E[编辑]
  A --> Q[测试]
  A --> C[清除缓存镜像]
  A --> V[设置可见性]
  A --> G[开启/关闭]
```

!!! tip "Scan for Exercises 会获取新的靶场"
    在磁盘上添加或更改靶场定义后，点击 **Scan for Exercises** 将其注册。发现过程可能报告扫描警告，这些警告会显示在表格上方的可关闭横幅中。

!!! warning "过期的缓存镜像会掩盖变更"
    缓存的靶场镜像可能掩盖已更改的 Dockerfile，导致下次启动运行旧的构建。点击每行的 **Delete cached Docker images** 操作，以强制下次启动时重新构建。
