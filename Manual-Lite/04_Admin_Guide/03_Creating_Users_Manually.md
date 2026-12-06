# 手动创建用户

当你需要一个不从公开注册表单开始的账户时，就手动创建用户：一个教师账户、一个测试账户，或一个你想预先批准以免进入待审批队列的学生。从 Users 标签页执行此操作。

## 前置条件

- 一个管理员账户。参见[管理员面板概览](01_Admin_Panel_Overview.md)。

## 打开创建表单

1. 打开管理员面板并点击侧边栏中的 **Users**。路由是 `/admin?tab=users`。
2. 点击面板顶部的 **Create New User** 展开表单。没有单独的屏幕；表单在用户表格上方内联展开。

<figure markdown>

![Users 标签页，展开的 Create New User 表单](img/admin-create-user.png)

<figcaption>Create New User 表单在 Users 标签页上内联展开，位于可搜索的用户表格上方。</figcaption>
</figure>

## 填写账户

1. 输入 **Username**。
2. 输入 **Email**。对一次性账户使用测试地址，例如 `tester@university.edu`。
3. 输入 **Password**。
4. 可选地勾选 **Pre-approved** 以跳过待审批队列。
5. 选择 **Role**：Student、Instructor 或 Admin。角色默认为 Student。
6. 点击 **Create User**。

**你应当看到：** 该账户出现在下方的用户表格中。预先批准的账户立即生效；未获批准的账户会进入待审批列表，仍需批准后用户才能登录。

```mermaid
flowchart LR
  F[Create New User 表单] --> D{已勾选 Pre-approved？}
  D -- 是 --> A[Active，可登录]
  D -- 否 --> P[Pending，需要批准]
  P --> A
```

!!! warning "密码中不能有感叹号"
    不要在密码中使用 `!` 字符。请改用 `#`。感叹号会破坏自动化靶场检查中的 shell 处理。

!!! note "预先批准不等同于角色"
    Pre-approved 只决定账户是否跳过待审批队列。Role 选择决定账户能做什么。授予 Admin 角色会给予完整的操作员访问权限；请慎重选择。

要批准你未批准而留下的账户，参见[批准新用户](02_Approving_New_Users.md)。要在创建后更改账户，参见[编辑用户账户](04_Editing_User_Accounts.md)。
