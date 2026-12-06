# 磁盘管理

靶场镜像和 Docker 构建缓存会随时间累积并占满主机磁盘。磁盘管理显示 Docker 正在使用的内容，并让你通过清理未使用的镜像和构建缓存来回收空间。当主机磁盘空间不足，或某个陈旧的缓存镜像掩盖了 Dockerfile 的更改时，就打开它。

## 前置条件

- 一个管理员账户。参见[管理员面板概览](01_Admin_Panel_Overview.md)。

## 所在位置

磁盘管理是从 **Exercises** 标签页启动的模态框，而不是一个独立屏幕。打开左侧边栏中的 **Exercises** 链接（或访问 `/admin?tab=exercises`），然后点击面板标题栏中的 **Disk Management** 按钮。

## 步骤

1. 从边栏打开 **Exercises** 标签页。
2. 点击标题栏中的 **Disk Management** 打开模态框。
3. 阅读四张用量卡片：**Images**、**Build Cache**、**Containers** 和 **Volumes**。每张卡片显示总大小以及可回收的空间量。
4. 点击 **Prune Images** 移除所有未被运行中容器使用的镜像。练习会在下次启动时重新构建。
5. 点击 **Prune Cache** 移除缓存的构建层。由于这些层需要从零重建，后续构建会更耗时。
6. 点击 **Refresh** 重新计算用量，或点击 **Close** 关闭模态框。

<figure markdown>

![显示用量卡片和清理按钮的磁盘管理模态框](img/admin-disk.png)

<figcaption>磁盘管理模态框，包含 Images、Build Cache、Containers 和 Volumes 用量卡片以及清理操作。</figcaption>
</figure>

## 你应该看到

清理之后，用量卡片会下降，以反映回收的空间。操作进行期间，按钮会显示 “Pruning...”。

!!! warning "清理会强制重建"
    两种清理操作都会破坏缓存。受影响的练习在下一次启动或构建时会更慢，因为镜像和层需要重建。只在需要空间时执行清理，不要把它当作例行维护。

!!! tip "按练习清理镜像是另一项独立操作"
    若要仅清除某一个练习的缓存镜像，请使用 Exercises 列表中该练习行上的 **Delete cached Docker images** 操作，而不是清理全部内容。相同的主机磁盘用量也会显示在 **System** 标签页的 Health 卡片上。
