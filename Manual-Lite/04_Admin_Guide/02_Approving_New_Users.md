# 批准新用户

注册是开放的，但每个自助注册的账户都会进入一个等待状态，直到管理员批准。你批准新用户以授予他们访问权限，或拒绝那些不应该拥有账户的人。每当 Pending 统计卡片显示非零计数时，就执行此操作。

## 前置条件

- 一个管理员账户。参见[管理员面板概览](01_Admin_Panel_Overview.md)。

## 注册如何到达你这里

当有人填写注册表单时，平台会创建账户但不予批准。平台账户本身既没有邮件验证步骤，也没有邀请门槛；管理员批准是唯一的关口。在你对它采取操作之前，该账户不执行任何操作。

```mermaid
stateDiagram-v2
  [*] --> Pending: 用户自助注册
  Pending --> Active: 管理员批准
  Pending --> Deleted: 管理员拒绝
  Active --> [*]
  Deleted --> [*]
```

## 打开待审批列表

侧边栏中没有 Pending 链接。从 **Pending** 统计卡片进入该列表。

1. 在 `/admin` 打开管理员面板。
2. 点击面板顶部的 **Pending** 统计卡片。路由变为 `/admin?tab=pending`。

**你应当看到：** **Pending Approvals** 面板列出每个等待决定的账户，并显示其用户名和邮箱（仅在 Privacy Mode 打开时遮蔽）。当没有人等待时，面板显示 "No pending users"。

<figure markdown>

![Pending Approvals 列表，每行带有 Approve 和 Reject 按钮](img/admin-pending.png)

<figcaption>Pending Approvals 列表显示每个自助注册的账户，并带有 Approve 和 Reject 按钮。</figcaption>
</figure>

## 批准或拒绝

1. 查看该行的身份（如果 Privacy Mode 打开则已遮蔽）。
2. 点击 **Approve**（绿色）以激活账户，或点击 **Reject**（红色）将其删除。

**你应当看到：** 该行从列表中消失，统计卡片上的 Pending 计数减一。已批准的用户可以立即登录。

!!! warning "拒绝是硬删除"
    Reject 不会软性拒绝或隔离账户。Reject 会直接删除用户记录。你打算保留的任何账户都应批准；只拒绝那些永远不应存在的账户。

!!! tip "先确认是真实申请人"
    仅当 Privacy Mode（可选侧边栏开关，默认关闭）打开时，此列表中的姓名和邮箱才会被遮蔽。如果需要在批准前确认申请人是谁，请从 Users 标签页打开该用户的详细信息。

如果已批准的用户无法登录，参见[登录问题](../07_Troubleshooting/01_Login_Issues.md)。
