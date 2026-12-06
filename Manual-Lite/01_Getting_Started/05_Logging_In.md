# 登录

登录会在平台上开启你的会话。你输入一次用户名和密码，平台便会带你进入你的仪表盘。当你首次登录或排查失败的登录尝试时，请阅读本页。

## 前置条件

- 一个已注册且经管理员审批的账户。参见[注册账户](04_Registering_an_Account.md)。
- 你的用户名和密码。

## 步骤

1. 在 `/login` 处打开登录页。
2. 输入你的 **“Username”**。
3. 输入你的 **“Password”**。
4. 点击 **“Sign In”**。

**你应当看到：**平台会让你登录并打开你的仪表盘。学生进入学生仪表盘；教师和管理员进入教师与管理员仪表盘。

<figure markdown>

![含用户名和密码字段以及 Sign In 按钮的登录界面](img/login.png)

<figcaption>登录界面接收用户名和密码；没有第二重身份验证步骤。</figcaption>
</figure>

## 登录时会发生什么

登录是单因素的：只有用户名和密码，没有第二重步骤。平台会校验你的凭据，然后根据你的账户状态为你引导路由。

```mermaid
flowchart TB
  A[输入用户名和密码] --> B[Sign In]
  B --> C{账户状态}
  C -->|已批准且启用| D[打开仪表盘]
  C -->|尚未批准| E[账户未获批准提示]
  C -->|未启用| F[账户已停用提示]
  C -->|密码错误或已锁定| G[用户名或密码错误]
  D --> H{需要修改密码？}
  H -->|是| I[前往修改密码]
  H -->|否| J[停留在仪表盘]
```

如果你的账户被标记为需要在首次登录时修改密码，平台会在你进入仪表盘之前将你送到修改密码界面。

## 登录失败时

| 消息 | 含义 | 该做什么 |
| --- | --- | --- |
| “Incorrect username or password” | 用户名或密码错误，或账户因失败次数过多而被锁定 | 重新仔细输入你的凭据。如果持续失败，参见[账户锁定](../07_Troubleshooting/02_Account_Locked.md)。 |
| “User account not approved. Please wait for admin approval.” | 管理员尚未批准你的账户 | 等待审批，然后登录。参见[注册账户](04_Registering_an_Account.md)。 |
| “User account is inactive” | 管理员已停用你的账户 | 联系你的教师或管理员。 |

!!! warning
    被锁定的账户会显示与简单拼写错误相同的 “Incorrect username or password” 消息。平台不会宣告锁定，因此如果你的正确密码反复被拒绝，请将其视为可能的锁定，并参见[账户锁定](../07_Troubleshooting/02_Account_Locked.md)。

!!! note
    反复的快速尝试会受到速率限制。如果你提交得太快，请暂停一分钟后再重试。

## 登录之后

熟悉一下布局：[界面导航](06_Navigating_the_Interface.md)。关于登录失败的更多内容，参见[登录问题](../07_Troubleshooting/01_Login_Issues.md)。
