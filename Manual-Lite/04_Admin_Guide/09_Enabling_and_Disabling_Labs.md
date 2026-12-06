# 启用和禁用靶场

你启用练习使其可用，禁用一个练习使其退出流通。该切换开关是决定学生能否看到练习的两道独立关卡之一；另一道是可见性。理解这一区别可以避免你隐藏本想发布的靶场。

## 前置条件

- 一个管理员账户。参见[管理员面板概览](01_Admin_Panel_Overview.md)。
- Exercises 标签页。参见[管理靶场](08_Managing_Labs.md)。

## 两道独立的关卡

只有当两道关卡都允许时，练习才会到达学生。

| 关卡 | 取值 | 设置位置 |
| --- | --- | --- |
| 活动状态 | Enabled 或 Disabled | 行上的眼睛切换开关，或批量切换 |
| 可见性 | Public、Course、Pending、Draft | 行上的 Visibility 选择框 |

无论可见性如何设置，已禁用的练习都会对学生隐藏。已启用的练习仍遵循其可见性：即使已启用，Draft 或 Course 练习也不会出现在公开目录中。

```mermaid
flowchart TD
  L[练习] --> A{已启用？}
  A -- 已禁用 --> H[对学生隐藏]
  A -- 已启用 --> V{可见性}
  V -- public --> P[在公开目录中]
  V -- course --> C[仅课程视图]
  V -- draft 或 pending --> H
```

## 启用或禁用一个练习

1. 在 Exercises 标签页上，使用 **Status** 侧边栏筛选到 **Disabled** 或 **Enabled**，或搜索该练习。
2. 点击该行上的 **Disable/Enable** 切换开关（眼睛图标）。在已禁用的行上提示文字为 “Enable”，在已启用的行上为 “Disable”。

**你应该看到：**该行的状态翻转。已禁用的行显示为灰暗并移动到 Disabled 状态筛选下；已启用的行出现在 Enabled 下。

<figure markdown>

![显示已启用和已禁用行以及 Status 筛选的 Exercises 表格](img/admin-exercises.png)

<figcaption>Status 侧边栏将已启用和已禁用的练习分开，眼睛切换开关翻转练习的活动状态。</figcaption>
</figure>

!!! note "可见性是单独设置的"
    要在不禁用练习的情况下发布或隐藏它，请更改行上的 Visibility 选择框，而不是眼睛切换开关。这两个设置相互独立。

要更改练习的名称、难度或赛道归属，参见[编辑靶场元数据](10_Editing_Lab_Metadata.md)。
