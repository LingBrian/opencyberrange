# 平台设置

平台设置是你调整整个平台行为的地方：通用身份值、安全限制、靶场默认值和 VPN 参数。当你需要更改作用于每个用户（而非单个课程或靶场）的值时，就打开它。

## 前置条件

- 一个管理员账户。参见[管理员面板概览](01_Admin_Panel_Overview.md)。

## 所在位置

设置屏幕是管理员面板的 **Settings** 标签页，可从左侧边栏的 **Settings** 链接进入（或直接访问 `/admin?tab=settings`）。设置分为四个类别标签页：General、Security、Labs 和 VPN。

四个设置类别以及每个类别所控制的内容。

```mermaid
flowchart LR
  S[设置标签页] --> G[General]
  S --> SE[Security]
  S --> L[Labs]
  S --> V[VPN]
  G --> A[平台级值]
  SE --> A
  L --> A
  V --> A
```

## 步骤

1. 从边栏打开 **Settings** 标签页。
2. 点击某个类别标签页：**General**、**Security**、**Labs** 或 **VPN**。
3. 编辑各行中的值。每一行都使用与其类型相匹配的控件：
   - 布尔值显示 **Enabled** / **Disabled** 切换按钮。
   - 键名包含 "color" 的值显示颜色选择器。
   - 其他任何值显示文本或密码输入框。带单位的键会在输入框旁显示单位。
4. 将鼠标悬停在设置名称旁的小 **i** 图标上以阅读其说明。
5. 点击 **Save Settings** 保存你的更改。

<figure markdown>

![Admin Settings 标签页，显示类别标签页和可编辑的设置行](img/admin-settings.png)

<figcaption>Settings 标签页顶部横排显示各分类标签，每个值对应一个可编辑行。</figcaption>
</figure>

## 你应该看到

点击 **Save Settings** 后，按钮会显示 “Saving...”，随后恢复为 “Save Settings”。你输入的值会在你切换类别并返回后仍然保留。

!!! warning "任何值中都不要使用感叹号"
    在任何凭据或密码设置中，用 `#` 代替 `!`。感叹号会通过 bash 历史展开破坏 shell 处理。

!!! warning "任何值中都不要使用 Unicode 破折号"
    不要将短破折号或长破折号粘贴到设置值中。PDF 报告生成器使用 latin-1 字体，遇到 Unicode 破折号会崩溃。请使用连字符、逗号、冒号或句点。

!!! note "机密值会被遮蔽"
    机密值会渲染为一行圆点。要更改它，你需要输入完整的新值；被遮蔽的占位符并不是存储的机密。

!!! tip "空类别是正常的"
    没有实际设置的类别会显示 “No settings in this category.”。这是预期行为，不是错误。
