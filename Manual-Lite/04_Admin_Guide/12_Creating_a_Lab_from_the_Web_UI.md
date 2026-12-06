# 从 Web UI 创建靶场

你通过管理员面板中的 Create Exercise 模态框创建新练习，而无需接触服务器文件系统。该模态框接受粘贴完整的 `lab.yaml`，或逐字段手动录入，然后注册该练习，使其可以分配给赛道并由学生启动。

## 前置条件

- 一个已登录管理员面板的[管理员账户](../01_Getting_Started/05_Logging_In.md)。
- 有效的靶场定义：要么是可供粘贴的完整 `lab.yaml`，要么是手动输入的元数据和 compose YAML。

## 步骤

1. 在左侧边栏中点击 **Exercises** 打开 `/admin?tab=exercises`。
2. 在面板顶部，点击 **+ Create Exercise**。**Create Exercise** 模态框打开。
3. 使用模态框顶部的标签按钮选择一种模式：
    - **Import from YAML** 将完整的 `lab.yaml` 粘贴到一个字段中。表单会将其解析为练习定义。
    - **Manual Entry** 手动填写名称、难度、类别、flag 和 compose 字段。
4. 为所选模式提供靶场内容。按精确格式 `OCR{...}` 设置 flag（仅限小写字母、数字和下划线）。
5. 点击 **Create** 注册该练习。

**你应该看到：**新练习出现在 Exercises 管理表格中。在你为它分配赛道和关卡之前，它不会显示在任何赛道中。

<figure markdown>

![带 Import from YAML 和 Manual Entry 模式标签页的 Create Exercise 模态框](img/admin-create-lab.png)

<figcaption>Create Exercise 模态框提供 Import from YAML 和 Manual Entry 两种模式来注册新练习。</figcaption>
</figure>

下面的生命周期展示了创建在练习对学生可见之前所处的位置。

```mermaid
flowchart LR
  A[创建练习] --> B[练习已注册]
  B --> C[分配赛道和关卡]
  C --> D[设置可见性]
  D --> E[启用练习]
  E --> F[对学生可见]
```

!!! note "分配赛道和关卡，以便学生能找到它"
    创建时未指定赛道或关卡的练习只会归入 Course Assessments。要将其放入某个赛道，请在 Edit Exercise 模态框中设置赛道和关卡。参见[管理赛道和关卡](18_Managing_Tracks_and_Levels.md)。

!!! warning "可见性和启用状态是两道独立的关卡"
    新练习必须已启用并具有适当的可见性（public、course、draft 或 pending），学生才能看到它。参见[启用和禁用靶场](09_Enabling_and_Disabling_Labs.md)。

!!! tip "flag 中不要使用感叹号"
    Flag 值和任何密码字段使用 `#` 而不是 `!`。将 flag 保留在 `OCR{...}` 内。

要在创建后编辑 compose YAML，参见[编辑 Docker Compose 文件](11_Editing_Docker_Compose_Files.md)。
