# 编辑 Docker Compose 文件

每个练习都运行自一个 Docker Compose 定义，该定义声明靶场的容器、网络和卷。当你需要更改镜像、添加服务、修复绑定挂载或调整靶场的环境变量时，可从 Edit Exercise 模态框的 Compose 标签页编辑该定义。

## 前置条件

- 一个已登录管理员面板的[管理员账户](../01_Getting_Started/05_Logging_In.md)。
- 该练习已存在于 Exercises 列表中。要创建全新的练习，参见[从 Web UI 创建靶场](12_Creating_a_Lab_from_the_Web_UI.md)。

## 步骤

1. 在左侧边栏中点击 **Exercises**。面板打开在 `/admin?tab=exercises`，并显示练习管理表格。
2. 找到你要更改的练习行。使用搜索框或左列中的主题和状态筛选来缩小列表范围。
3. 点击该行上的 **edit**（铅笔）操作。**Edit Exercise** 模态框打开。
4. 在模态框顶部，点击 **Compose** 标签页。该练习的 compose YAML 会加载到编辑器中。
5. 在 YAML 编辑器中做出更改。保持服务名、镜像引用和卷路径有效。
6. 点击 **Save** 将 compose 文件写回该练习。

**你应该看到：**模态框确认已保存，下次该练习启动时将使用更新后的 compose 定义。

<figure markdown>

![显示 Details 和 Compose 标签页的 Edit Exercise 模态框](img/admin-edit-compose.png)

<figcaption>Edit Exercise 模态框提供 Details 和 Compose 标签页；Compose 标签页包含靶场的 docker-compose YAML。</figcaption>
</figure>

!!! warning "绑定挂载必须使用宿主机路径变量"
    靶场 compose 文件中的相对路径是相对于后端容器解析的，而不是宿主机，因此它们指向错误的目录。将绑定挂载写为 `${LABS_HOST_PATH}/...`，以便靶场启动时宿主机路径能正确解析。

!!! warning "保存 compose 不会重新构建缓存的镜像"
    保存的 compose 文件会在下次启动时使用，但先前构建缓存的镜像会按原样重用。如果你的更改涉及 Dockerfile 或镜像构建，请先用每行的 **Delete cached Docker images** 操作清除缓存镜像，然后启动练习使其重新构建。缓存操作参见[管理靶场](08_Managing_Labs.md)。

!!! note "compose 值中不要使用 Unicode 破折号"
    不要将短破折号或长破折号粘贴到任何值中。使用普通的连字符或逗号。

如果靶场在编辑 compose 后启动失败，参见[靶场启动失败](../07_Troubleshooting/03_Lab_Fails_to_Start.md)。
