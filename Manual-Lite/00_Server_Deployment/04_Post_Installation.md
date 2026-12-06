# 安装后配置

安装完成后，你需要完成首次运行的安装向导、创建管理员账户，并确认平台运行正常。这一步只需在任何人首次打开平台时做一次。

!!! note "安装后实验室环境仍在继续构建"
    安装程序会很快把平台交给你，然后在后台预构建每个靶场镜像，这样你无需等待即可立即配置靶场。练习会显示**准备中**，直到其镜像构建完成，之后即可瞬间启动；Level-1 靶场最先构建，仪表盘上的横幅会显示已就绪的数量。

## 前置条件

- 已完成的[本地部署](02_Local_Deployment.md)或[云部署](03_Cloud_Deployment.md)。
- 一台可访问服务器的浏览器。

## 首次运行的安装向导

当数据库中没有任何用户时，导航守卫会检查 `/api/setup/status`，发现安装未完成，并将浏览器重定向到 `/setup`。该向导共有四个步骤。

下图展示从首次加载页面到管理员进入仪表盘的向导流程。

```mermaid
sequenceDiagram
    participant B as 浏览器
    participant API as 后端 API
    B->>API: GET /api/setup/status
    API-->>B: setup_complete false
    B->>B: 第 1 步 管理员账户
    B->>B: 第 2 步 安全设置
    B->>B: 第 3 步 可选模块
    B->>B: 第 4 步 审阅并完成
    B->>API: POST /api/setup/complete
    API-->>B: 已创建管理员并签发 JWT
    B->>B: 已登录，重定向到仪表盘
```

### 第 1 步：管理员账户

填写用户名、邮箱、密码和确认密码字段，然后点击 **下一步**。密码必须至少八个字符，且包含一个大写字母、一个小写字母和一个数字。请使用诸如 `ChangeThisNow#2026` 的强口令。如果安装程序设置了安装令牌，此步骤还会显示一个 **安装令牌** 字段；在点击 **下一步** 之前，粘贴安装程序打印的令牌（见下方说明）。

### 第 2 步：安全设置

设置 **需要管理员审批** 开关。开启审批后，新注册会停留在待审批队列中，直到管理员批准。点击 **下一步**。

### 第 3 步：可选模块

查看可选模块步骤，然后点击 **下一步**。

### 第 4 步：审阅并完成

审阅你的选择并确认。向导会向 `/api/setup/complete` 发送 POST 请求，该请求会创建管理员账户、写入默认数据，并返回一个 JWT，因此你会立即以管理员身份登录。

!!! note "安装令牌"
    安装程序会生成一个一次性的 **安装令牌**，并在其输出末尾打印（它也会作为 `SETUP_TOKEN` 写入平台的 `.env`）。没有该令牌，向导的 **管理员账户** 步骤不会创建管理员账户，因此任何最先访问服务器的人都无法抢先认领管理员账户。请从安装输出中复制令牌到 **安装令牌** 字段，然后在管理员账户创建后从 `.env` 中删除 `SETUP_TOKEN` 行。未设置该令牌的隔离安装不会显示此字段。

!!! warning "向导只运行一次"
    安装是单次性的。后端通过一个咨询锁和状态检查来保护 `/api/setup/complete`，因此第二次运行会返回错误。一旦存在任何用户，该向导便不会再渲染。

!!! note "如果已预置默认管理员"
    此版本仅通过首次运行的安装向导创建第一位管理员，该向导会提示你输入自己的用户名和密码。不存在预置的默认管理员，也没有需要更改的默认密码。

## 验证安装

以管理员身份登录，并在管理员面板中打开系统标签页，即可确认平台已启动。

<figure markdown>

![运行中安装的管理员系统标签页](img/post-install-admin.png)

<figcaption>健康安装的管理员系统标签页可确认平台正在运行。</figcaption>
</figure>

在服务器 shell 中，运行以下验证检查：

```bash
cd ~/opencyberrange
docker compose ps
curl -s localhost:8000/health
wg show
sysctl net.ipv4.ip_forward
```

| 检查 | 预期结果 |
|-------|-----------------|
| `docker compose ps` | `ocr-frontend`、`ocr-backend`、`ocr-db` 正在运行 |
| `curl localhost:8000/health` | 后端返回健康的 JSON 响应 |
| `wg show` | WireGuard 接口及其公钥 |
| `sysctl net.ipv4.ip_forward` | `net.ipv4.ip_forward = 1` |

最后，从练习目录中启动一个测试靶场，然后通过 VPN 连接并 ping 靶场目标。参见[启动靶场](../02_Student_Guide/04_Launching_a_Lab.md)和[测试你的连接](../05_VPN_Setup_Guide/07_Testing_Your_Connection.md)。

!!! note "日后更新：使用 sudo，而不要直接 git pull"
    安装程序和更新程序在 `sudo` 下以 root 运行，因此它们以 root 身份拉取并写入日志，并在你的克隆副本中留下 root 所有的文件（其 `.git` 元数据、`scripts/install.log`，以及更新时的 `scripts/deploy.log`）。请用受支持的方式更新，即 `sudo bash scripts/deploy-updates.sh`，它会拉取最新内容并以 root 重新部署。以普通用户身份直接执行 `git pull` 可能在这些 root 所有的文件上因权限错误而失败；若如此，用 `sudo chown -R "$USER:$USER" ~/opencyberrange` 收回所有权后再次拉取。

如果安装后登录失败，请参见[登录问题](../07_Troubleshooting/01_Login_Issues.md)。
