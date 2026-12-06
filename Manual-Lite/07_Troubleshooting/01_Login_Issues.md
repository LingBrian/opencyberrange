# 登录问题

当你无法登录平台时，请使用本页。登录表单接收你的**用户名**和**密码**，而一次失败的尝试无论底层原因是什么，都只返回一条通用消息，因此下面的步骤会逐一走过你仅凭屏幕无法区分的各种情况。

## 前置条件

- 一个已注册且经管理员审批的账户。参见[注册账户](../01_Getting_Started/04_Registering_an_Account.md)。
- 你的平台实例的正确登录 URL。

## 你在哪里登录

登录界面位于 `/login`。输入你的用户名（不是邮箱）和密码，然后提交。

<figure markdown>

![含用户名和密码字段的平台登录界面](img/login-screen.png)

<figcaption>登录界面接收你的用户名和密码；登录失败时只显示一条通用错误。</figcaption>
</figure>

## 症状、原因与修复

| 症状 | 可能的原因 | 修复 |
| --- | --- | --- |
| “Incorrect username or password” | 密码错误、用户名错误，或账户已锁定（这三种情况返回的消息相同） | 仔细重新输入密码，确认你输入的是用户名而不是邮箱；如果仍然失败，请阅读[账户锁定](02_Account_Locked.md) |
| 即使你确信密码正确，密码仍被拒绝 | Caps Lock 处于开启状态，或末尾多了一个空格；密码区分大小写 | 在关闭 Caps Lock、没有前导或尾随空格的情况下重新输入密码 |
| 输入邮箱时登录失败 | 表单期望的是用户名，而不是邮箱 | 使用你在注册时选择的用户名 |
| “User account not approved. Please wait for admin approval.” | 账户已存在，但管理员尚未批准 | 等待审批；管理员会把它从待审批列表中清除 |
| “User account is inactive” | 管理员已停用该账户 | 联系管理员重新启用它 |
| 你被带到修改密码界面 | 该账户被标记为在首次登录时修改密码 | 设置新密码；修改后该标记清除，你会进入仪表盘。参见[修改密码](../02_Student_Guide/17_Changing_Your_Password.md) |
| 反复快速尝试会立刻开始失败 | 登录按来源限速为每分钟约 10 次尝试 | 等待一分钟，然后放慢速度重试 |

!!! warning
    被锁定的账户会返回与简单拼写错误相同的 “Incorrect username or password” 消息。平台这样做是故意的，好让外人无法判断某个用户名是否存在或被锁定。如果你正确的密码持续失败，请假定账户已锁定，并阅读[账户锁定](02_Account_Locked.md)。

!!! note
    注册是开放的，但以管理员手动审批为门槛。没有电子邮件验证步骤，也没有需要完成的第二因素；你只需等待管理员批准该账户。

## 登录决策流程

下图展示了平台如何决定是否为你签发会话。

```mermaid
flowchart TD
  A[提交用户名和密码] --> B{凭据匹配且账户未锁定}
  B -- 否 --> C[Incorrect username or password]
  B -- 是 --> D{账户已批准}
  D -- 否 --> E[User account not approved]
  D -- 是 --> F{账户处于启用状态}
  F -- 否 --> G[User account is inactive]
  F -- 是 --> H{必须修改密码}
  H -- 是 --> I[重定向到修改密码]
  H -- 否 --> J[登录进入仪表盘]
```

## 相关页面

- [账户锁定](02_Account_Locked.md)
- [登录](../01_Getting_Started/05_Logging_In.md)
- [修改密码](../02_Student_Guide/17_Changing_Your_Password.md)
