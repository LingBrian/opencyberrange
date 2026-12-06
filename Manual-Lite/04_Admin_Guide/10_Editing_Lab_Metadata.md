# 编辑靶场元数据

你编辑练习的元数据来修正其名称、设置运行时长、设置难度，或将其移动到不同的赛道和关卡。Edit Exercise 模态框的 Details 标签页包含这些字段。

## 前置条件

- 一个管理员账户。参见[管理员面板概览](01_Admin_Panel_Overview.md)。
- Exercises 标签页。参见[管理靶场](08_Managing_Labs.md)。

## 打开 Details 标签页

1. 在 Exercises 标签页上找到该练习，点击该行上的 **Edit exercise** 操作（铅笔图标）。
2. 模态框打开后顶部有两个标签页：**Details** 和 **Compose**。保持在 **Details** 上。

<figure markdown>

![Edit Exercise 模态框打开在 Details 标签页，显示名称、时长、难度、赛道和关卡字段](img/admin-edit-lab.png)

<figcaption>Edit Exercise 模态框的 Details 标签页用于编辑练习的名称、时长、难度、赛道和关卡。</figcaption>
</figure>

## Details 标签页上的字段

| 字段 | 设置内容 |
| --- | --- |
| Name | 目录和表格中显示的练习名称 |
| Duration (minutes) | 预期的运行时长 |
| Difficulty | Beginner、Intermediate 或 Advanced |
| Track | 练习所属的赛道；不属于任何赛道时为 Course Assessments |
| Level | 所选赛道内的关卡；选中赛道后出现 |

Compose 标签页包含 Docker Compose 定义，与元数据是两回事。

## 保存更改

1. 编辑你需要的字段。
2. 点击 **Save Changes**。

**你应该看到：**模态框关闭，该行反映新的值，例如更改后的难度标记或赛道归属。

```mermaid
flowchart LR
  R[练习行] --> P[点击铅笔]
  P --> D[Details 标签页]
  D --> N[名称、时长、难度]
  D --> T[赛道和关卡]
  N --> S[保存更改]
  T --> S
```

!!! warning "重新扫描可能覆盖手动编辑"
    某些元数据在扫描期间从磁盘上的靶场定义读取。在此处编辑字段后再运行 **Scan for Exercises**，可能用定义中的值覆盖你的更改。若希望更改在扫描后仍然保留，请直接编辑靶场定义本身。

!!! note "难度是单个词"
    难度值存储在一个较短的列中。请使用单个词的值（Beginner、Intermediate、Advanced）；复合值可能无法保存。

要将练习分配到一个尚不存在的赛道，请先在 Exercises 的 Tracks and Levels 下创建该赛道。若要更改活动状态或可见性而非元数据，参见[启用和禁用靶场](09_Enabling_and_Disabling_Labs.md)。
