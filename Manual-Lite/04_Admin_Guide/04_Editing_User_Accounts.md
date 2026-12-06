# 编辑用户账户

你编辑用户以更正用户名或邮箱、更改角色、切换批准或活动状态，或强制更改密码。每个账户的编辑都在一个从 Users 标签页打开的模态框中完成。

## 前置条件

- 一个管理员账户。参见[管理员面板概览](01_Admin_Panel_Overview.md)。

## 打开 Edit User 模态框

1. 打开管理员面板并点击侧边栏中的 **Users**（`/admin?tab=users`）。
2. 找到该账户。使用搜索框匹配用户名或邮箱，或按状态和角色筛选。
3. 点击该行上的 **Edit User** 操作（铅笔图标）。

**你应当看到：** **Edit User** 模态框打开，标题为该账户的用户名，并分为 Account Information 分区和 Account Status 分区。

## 你可以更改的字段

| 字段 | 分区 | 作用 |
| --- | --- | --- |
| Username | Account Information | 重命名登录名 |
| Email | Account Information | 更改联系地址 |
| New Password | Account Information | 设置新密码；留空则保留当前密码 |
| Confirm New Password | Account Information | 必须与新密码一致 |
| Approved | Account Status | 切换该账户是否已通过批准 |
| Role | Account Status | Student、Instructor 或 Admin |
| Active | Account Status | 切换该账户是否可以使用 |
| Force password change on next login | Account Status | 要求下次登录时更改密码 |

用户表格会在 Username 单元格中用锁形徽章标记必须更改密码的账户。

## 保存

1. 更改你需要的字段。
2. 点击 **Save Changes**。

**你应当看到：** 模态框报告成功，表格中的行反映该更改。

```mermaid
flowchart LR
  R[用户行] --> P[点击铅笔]
  P --> M[Edit User 模态框]
  M --> A[Account Information]
  M --> S[Account Status]
  A --> SV[Save Changes]
  S --> SV
```

!!! warning "角色更改可能提升为管理员"
    将 Role 设置为 Admin 会给予该账户对管理员面板的完整操作员访问权限。只在你确实需要时才更改角色。

!!! warning "绝不要重置真实学生"
    New Password 字段会更改账户的密码。绝不要在真实学生账户上设置密码。任何密码示例都请使用 `@university.edu` 测试账户或 `testadmin` 账户。参见[重置用户密码](06_Resetting_User_Passwords.md)。

要解锁已锁定的账户而不是编辑它，参见[锁定与解锁用户](05_Locking_and_Unlocking_Users.md)。要删除账户，参见[删除用户](07_Deleting_Users.md)。
