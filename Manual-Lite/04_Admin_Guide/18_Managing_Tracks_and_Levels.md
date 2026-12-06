# 管理赛道和关卡

赛道是有主题的学习路径，关卡是赛道内承载练习的有序阶段。你在 Curriculum Management 视图中管理两者，在那里创建赛道、添加关卡、编辑其详情，并删除不再需要的项。练习被放入关卡，以便学生按顺序逐步完成。

## 前置条件

- 一个已登录管理员面板的[管理员账户](../01_Getting_Started/05_Logging_In.md)。

## 赛道、关卡和练习之间的关系

下图展示了你在该视图中管理的容器包含关系。

```mermaid
flowchart TD
  T[赛道] --> L1[关卡 1]
  T --> L2[关卡 2]
  L1 --> E1[练习]
  L1 --> E2[练习]
  L2 --> E3[练习]
```

## 步骤

1. 在左侧边栏中点击 **Exercises** 打开 `/admin?tab=exercises`。
2. 在左栏的 Management 下点击 **Tracks & Levels**。**Curriculum Management** 视图会加载。
3. 创建赛道：点击 **+ Create Track**，填写赛道详情并保存。该赛道会带着关卡数和练习数出现在列表中。
4. 点击赛道的标题行以展开它。赛道操作及其关卡会出现。
5. 添加关卡：在展开的赛道上点击 **+ Add Level**，填写关卡编号、名称和描述，然后保存。
6. 编辑赛道或关卡：点击 **Edit Track** 或关卡的 **Edit** 按钮，更改字段并保存。
7. 删除关卡：点击关卡的 **Delete** 按钮。当关卡仍包含练习时，该按钮被禁用。

**你应该看到：**新的赛道和关卡会立即出现在列表中，并且在你向它们分配练习时，其练习计数会更新。

<figure markdown>

![展开某个赛道的 Tracks and Levels 管理视图](img/admin-tracks.png)

<figcaption>Curriculum Management 视图列出赛道、其关卡，以及每个条目的 Edit、Delete 和 Add Level 操作。</figcaption>
</figure>

!!! warning "仍包含练习的关卡无法删除"
    当关卡仍持有练习时，其 Delete 操作被禁用。请先重新分配或移除这些练习，然后删除该关卡。

!!! warning "删除赛道会级联删除"
    删除赛道会连同其关卡一起移除。删除前请确认该赛道中已没有你想保留的内容。

!!! note "让名称不超过字段长度限制"
    赛道名称、关卡名称和难度值都以短字符串存储。请使用单词形式的难度值，以便适配该列。

Curriculum Management 是 Exercises 内的子视图，而不是顶级标签页；旧的 `?tab=curriculum` 链接仍会解析到这里。要将练习分配到关卡，请在[编辑靶场元数据](10_Editing_Lab_Metadata.md)模态框中设置其赛道和关卡。要更改显示顺序，参见[重排赛道和关卡](19_Reordering_Tracks_and_Levels.md)。
