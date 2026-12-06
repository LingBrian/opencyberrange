# 重置用户密码

当用户无法登录且需要一个已知凭据来恢复时，或当你设置测试或教师账户时，你会重置密码。重置功能位于 Edit User 模态框内，而不是一个单独的行按钮。

## 前置条件

- 一个管理员账户。参见[管理员面板概览](01_Admin_Panel_Overview.md)。

!!! warning "绝不要重置真实学生"
    重置密码会改变真实人物的登录方式，属于违反政策的行为。绝不要重置真实学生账户。你记录或演练的每一次重置，都请使用 `@university.edu` 测试账户或 `testadmin` 账户。当你需要以学生身份进行故障排除时，请使用只读的 View As 功能，而不是更改他们的凭据。

## 设置新密码

1. 打开管理员面板并点击侧边栏中的 **Users**（`/admin?tab=users`）。
2. 找到该账户，例如一个测试学生，如 `taylor_nguyen@university.edu`。
3. 点击 **Edit User** 操作（铅笔图标）打开模态框。
4. 在 Account Information 分区中，在 **New Password** 中输入新密码，并在 **Confirm New Password** 中重复输入。两者都留空则保留当前密码。
5. 可选地勾选 Account Status 分区中的 **Force password change on next login**，以便用户下次登录时必须设置自己的密码。
6. 点击 **Save Changes**。

**你应当看到：** 模态框确认保存。如果你勾选了强制更改选项，该用户的行会在 Username 单元格中显示一个锁形徽章，并且用户下次登录时会被提示更改密码。

```mermaid
flowchart LR
  E[Edit User 模态框] --> N[New Password 与 Confirm]
  N --> F{下次登录强制更改？}
  F -- 是 --> P[用户下次登录时必须重置]
  F -- 否 --> D[密码已设置，无提示]
  P --> S[Save Changes]
  D --> S
```

!!! warning "密码中不能有感叹号"
    不要在密码值中使用 `!`。请改用 `#`。

要更改其他账户字段，参见[编辑用户账户](04_Editing_User_Accounts.md)。如果用户在重置后仍不断被锁定，参见[账户已锁定](../07_Troubleshooting/02_Account_Locked.md)。
