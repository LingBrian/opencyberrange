# 锁定与解锁用户

账户在太多次登录失败后会自行锁定。你从 Users 标签页解锁它，以便该人能够再次登录。当用户报告被拒之门外，或 Locked 统计卡片显示非零计数时，就执行此操作。

## 前置条件

- 一个管理员账户。参见[管理员面板概览](01_Admin_Panel_Overview.md)。

## 锁定是自动的

没有手动锁定按钮。平台在连续多次登录失败后自行锁定账户。锁定是一种防御措施；你并不触发它。对登录界面上的学生来说，已锁定的账户仍然返回通用的 "Incorrect username or password" 消息，这使攻击者无从得知某个账户是否存在或已被锁定。

解锁是唯一的手动操作。它与禁用账户是分开的，那是另一个控件。下图展示两者的关系。

```mermaid
stateDiagram-v2
  [*] --> Active: 已批准
  Active --> Locked: 登录失败次数过多
  Locked --> Active: 管理员解锁
  Active --> Disabled: 管理员禁用
  Disabled --> Active: 管理员启用
```

## 查找已锁定的账户

1. 打开管理员面板并点击侧边栏中的 **Users**（`/admin?tab=users`）。
2. 在状态筛选器中，选择 **Locked**。

**你应当看到：** 表格收窄到当前带有 "Locked" 徽章的账户。面板顶部的 Locked 统计卡片显示相同的计数。

<figure markdown>

![Users 标签页筛选为已锁定账户，每行带有一个解锁操作](img/admin-locked-users.png)

<figcaption>按 Locked 状态筛选 Users 表格后只显示已锁定的账户，每个都带有一个 Unlock 操作。</figcaption>
</figure>

## 解锁账户

1. 在已锁定的行上，点击 **Unlock** 操作（打开的挂锁图标）。Unlock 操作只出现在已锁定的行上。

**你应当看到：** "Locked" 徽章清除，失败尝试计数重置，用户可以再次登录。

!!! note "锁定不同于禁用"
    已锁定的账户是平台在登录失败后将其拒之门外的账户；Unlock 会恢复它。已禁用的账户是你有意停用的账户；你用 Disable/Enable 开关重新启用它，而不是 Unlock。有关禁用控件，参见[删除用户](07_Deleting_Users.md)。

!!! tip "确认凭据"
    解锁不会更改密码。如果用户不断锁住账户，存储的密码可能是错的。参见[重置用户密码](06_Resetting_User_Passwords.md)和[账户已锁定](../07_Troubleshooting/02_Account_Locked.md)。
