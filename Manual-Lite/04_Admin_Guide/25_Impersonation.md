# 模拟（Impersonation）

平台有两个彼此独立、都涉及以他人身份操作的功能，而且“Impersonate”一词在两个功能中都会出现。它们作用不同，你需要按意图在两者之间选择。使用 **View As** 可以完全按学生看到的样子查看平台，而不更改任何内容。使用 **Launch As**（在会话卡片上也标记为 **Impersonate**）可以把你自己的 RangeBox 桥接到学生的靶场网络上，以便你访问他们正在运行的目标。

## 前置条件

- 一个管理员账户。参见[管理员面板概览](01_Admin_Panel_Overview.md)。
- 对于 Launch As，需要一个活动的学生靶场会话，或一个要启动的学生和靶场。参见[监控活动会话](13_Monitoring_Active_Sessions.md)。

## 两个功能对比

两种模拟路径以及各自授予的能力。

```mermaid
flowchart TD
  subgraph ViewAs[View As 只读]
    V1[以学生身份开始预览] --> V2[横幅在整个应用中出现]
    V2 --> V3[变更在服务器端被阻止]
    V3 --> V4[退出预览]
  end
  subgraph LaunchAs[Launch As 会话桥接]
    L1[选择学生和靶场或一个会话] --> L2[启动或 Impersonate]
    L2 --> L3[管理员 RangeBox 加入学生网络]
    L3 --> L4[断开连接]
  end
```

| 方面 | View As | Launch As |
| --- | --- | --- |
| 作用 | 按该学生的方式渲染平台界面 | 将你的 RangeBox 连接到学生的靶场网络 |
| 变更 | 被阻止：启动靶场、提交 Flag 和编辑操作都会返回错误 | 对学生正在运行的目标拥有完整网络访问权限 |
| 可见提示 | 全应用横幅显示 VIEWING AS | Monitoring 中一个已桥接的会话 |
| 如何退出 | 横幅中的 Exit Preview 按钮 | Disconnect |
| 从哪里启动 | 用户和课程上下文 | Monitoring 标签页：Launch As Student，或会话卡片上的 Impersonate 按钮 |

## 步骤：View As（只读）

1. 从用户或课程上下文启动预览。
2. 确认顶部横幅显示 **VIEWING AS**、学生的标签，以及 “Read-only mode. Actions like launching labs are disabled.”。
3. 以该学生的身份浏览仪表盘、赛道和课程。任何启动靶场、提交 Flag 或保存更改的尝试都会被服务器拒绝。
4. 点击横幅中的 **Exit Preview** 返回你自己的账户。

<figure markdown>

![全应用模拟横幅，在只读模式下显示 VIEWING AS](img/admin-impersonation.png)

<figcaption>View As 状态：只读横幅标出你正在预览的学生，并提供 Exit Preview。</figcaption>
</figure>

## 步骤：Launch As（会话桥接）

1. 从边栏打开 **Monitoring** 标签页。
2. 点击 **Launch As Student**，选择一个学生和一个靶场，然后点击 **Launch**。所产生的会话会被标记为由管理员发起。
3. 要桥接到一个已经在运行的会话，点击该会话卡片上的 **Impersonate**。你的 RangeBox 会加入学生的靶场网络。
4. 完成之后，使用 **Disconnect** 断开桥接。

## 你应该看到

在 View As 中，横幅在每个页面上都保持可见，且在你退出之前所有变更操作都会失败。在 Launch As 中，你可以从你的 RangeBox 访问学生的靶场目标。

!!! note "只读是在服务器端强制执行的"
    View As 在服务器端阻止每一个创建、更新和删除请求，仅将退出和更改密码操作列入白名单。界面中有些变更按钮尚未在视觉上被禁用，因此某个按钮可能看起来可点击，但该操作仍会失败。请把横幅作为你处于只读状态的信号。

!!! warning "你无法冒充管理员，也无法叠加多层模拟"
    View As 拒绝对管理员账户使用，也拒绝在当前已有预览活动时启动第二个预览。请先退出当前预览。
