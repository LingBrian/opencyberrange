# 首次设置

首次运行的 “Setup” 向导会创建第一个管理员账户，并初始化平台默认值。你在平台安装完成后、任何人能够注册或登录之前，一次性完成这一流程。如果你负责搭建一个全新实例，请阅读本页。

## 前置条件

- 一个已部署并正在运行的平台。参见[本地部署](../00_Server_Deployment/02_Local_Deployment.md)或[云部署](../00_Server_Deployment/03_Cloud_Deployment.md)。
- 一个能通过 HTTPS 访问平台地址的浏览器。

## 向导何时出现

在浏览器中打开平台。在尚不存在任何用户账户时，平台会将你引导至 `/setup` 处的 “Setup” 向导。一旦存在任意用户，该向导即关闭：此时打开 `/setup` 会改为将你送到登录页。该向导对每个实例只运行一次。

```mermaid
stateDiagram-v2
  [*] --> CheckStatus
  CheckStatus --> Wizard: 尚无用户
  CheckStatus --> Login: 已存在用户
  Wizard --> CreateAdmin: 点击 “Complete Setup”
  CreateAdmin --> AdminPanel: 以管理员身份登录
  AdminPanel --> [*]
```

## 步骤

向导会依次经过四个步骤。使用 **“Next”** 前进，使用 **“Back”** 返回。

1. **“Account”**：输入管理员的 **“Username”**、**“Email”**、**“Password”** 和 **“Confirm Password”**，以及安装程序在安装结束时打印的 **“Setup token”**（它也存在于服务器的 `.env` 中，名为 `SETUP_TOKEN`）。然后点击 **“Next”**。用户名必须至少 3 个字符，邮箱必须有效并使用真实可路由的域名，例如 `example.com`（仅内部使用的后缀如 `.local` 能通过此步骤，但当你点击 **“Complete Setup”** 时会被拒绝），密码必须至少 8 个字符且包含一个大写字母、一个小写字母和一个数字。两个密码字段必须一致。
2. **“Security”**：保持 **“Require Admin Approval”** 开启（默认值），这样每个注册的账户在能够登录前都会等待你的审批，然后点击 **“Next”**。
3. **“Modules”**：开启你希望可用的任意可选模块，然后点击 **“Next”**。这些开关默认关闭，你之后可以在 Admin Settings 中更改，因此现在可以放心地保持关闭。
4. **“Review & Complete”**：核对摘要网格，然后点击 **“Complete Setup”**。

**你应当看到：**平台会创建你的管理员账户，让你登录，并打开 Admin 面板。

!!! note
    第一个账户存在后，“Setup” 向导便无法再访问。如果你在运行中的平台上打开 `/setup`，你会落在登录页。无法重新运行该向导；之后的更改在 Admin Settings 中进行。

!!! warning
    请谨慎选择管理员凭据。该向导创建的是最初唯一存在的账户，而该管理员负责审批其他所有人。请将密码存放在安全的地方。

## 设置之后

你已以管理员身份登录。接下来的步骤：

- 告知学生如何注册：[注册账户](04_Registering_an_Account.md)。
- 审批陆续提交的账户（参见你的管理员指南）。
- 确认安装状态正常：[安装后检查](../00_Server_Deployment/04_Post_Installation.md)。

如果向导没有在你预期时出现，说明平台已有用户；请在[登录](05_Logging_In.md)处登录，或参见[登录问题](../07_Troubleshooting/01_Login_Issues.md)。
