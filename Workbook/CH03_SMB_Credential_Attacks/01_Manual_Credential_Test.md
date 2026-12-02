# 练习 3.1：手动凭据测试

## 开始之前

在第 2 章中，你访问了匿名共享并枚举了用户名。那些匿名共享没有认证；任何人都能浏览。但现实中的大多数 SMB 共享都需要用户名和口令。本次练习教你使用凭据向 SMB 认证，从最基础的方法开始：为一个已知用户名猜测常见口令。

## 场景

FinanceCorp 的匿名共享已经评估完毕。James Mitchell 想测试是否有任何共享要求弱凭据。你从枚举工作中得到了一个用户名；现在手动尝试常见口令。目标上运行着 Samba 服务器，至少有一个共享需要认证。

## 你的目标

- 使用发现的凭据认证到受保护的 SMB 共享
- 理解 SMB 认证错误码及其泄露的信息
- 演示弱凭据对受保护共享的影响
- 获取 Flag

---

## 背景：理解 SMB 认证

当你连接到受保护的共享时，SMB 使用 **NTLM 质询-响应认证**。过程如下：

1. 你的客户端发送一个包含用户名的会话建立请求
2. 服务器返回一个随机的**质询**（nonce）
3. 你的客户端通过把口令与质询一起哈希，计算出一个**响应**
4. 服务器执行相同的计算并比较结果

如果凭据错误，服务器返回一个 **NT_STATUS** 错误码。这些代码是情报；它们告诉你关于该账户的一些信息，而不仅仅是登录失败：

| 代码 | 含义 |
|------|---------|
| `NT_STATUS_LOGON_FAILURE` | 用户名或口令错误 |
| `NT_STATUS_ACCOUNT_LOCKED_OUT` | 失败尝试过多；账户已锁定 |
| `NT_STATUS_ACCOUNT_DISABLED` | 账户存在但已禁用 |
| `NT_STATUS_PASSWORD_EXPIRED` | 账户存在，口令需要重置 |

如果凭据正确，你会得到 `smb: \>` 提示符；静默成功。没有 “login successful” 横幅。没有错误就是确认。

关于内联口令的说明：语法 `smbclient -U user%pass` 会把口令直接留在你的 shell 历史记录中。在真实项目中，请使用交互式提示，或事后清除历史记录。

## 工具入门：使用 smbclient 进行 SMB 认证

你在第 2 章已经了解 `smbclient`。认证会增加 `-U` 标志：

!!! kali "使用 smbclient 认证到共享"
    三种语法涵盖你需要的各种情况。内联形式把口令直接放进命令，交互式形式会提示输入口令，而 IPC$ 形式则在不接触数据共享的情况下测试这对凭据。

    内联口令（口令在命令中可见）：

    ```bash
    smbclient //<target_ip>/private -U admin%password
    ```

    交互式口令（提示输入，口令隐藏）：

    ```bash
    smbclient //<target_ip>/private -U admin
    ```

    针对 IPC$ 测试凭据：

    ```bash
    smbclient //<target_ip>/IPC$ -U admin%password -c 'exit'
    ```

    IPC$ 是一种特殊的进程间通信共享，存在于每一台 Windows 和 Samba 服务器上。如果针对 IPC$ 认证成功，说明这对凭据在整个系统范围内有效；无论你能访问哪些数据共享。

**成功是什么样：**

```
Try "help" to get a list of possible commands.
smb: \>
```

**失败是什么样：**

```
session setup failed: NT_STATUS_LOGON_FAILURE
```

---

## 操作步骤

### 第 1 步：启动练习

在浏览器中打开平台并启动练习环境。

- 导航到 **练习** → **SMB 凭据攻击** → **Level 1**
- 在 “手动凭据测试” 上点击**启动**
- 等待状态变为**运行中**
- 记下活动实验视图中显示的**目标 IP**

### 第 2 步：验证 SMB 正在运行

!!! kali "确认 445 端口开放"
    在尝试认证之前，先确认目标正在监听 445 端口：

    ```bash
    nmap -p 445 <target_ip>
    ```

    你应该会看到 445 端口处于**开放**状态。如果它显示为关闭或被过滤，请稍等片刻让实验环境完成启动，然后重试。

### 第 3 步：尝试匿名访问 private 共享

!!! kali "尝试匿名访问"
    在使用凭据之前，先确认该共享确实需要认证。尝试一次匿名连接：

    ```bash
    smbclient //<target_ip>/private -N
    ```

    `-N` 标志会抑制口令提示，在不提供任何凭据的情况下连接。你应该会看到：

    ```
    tree connect failed: NT_STATUS_ACCESS_DENIED
    ```

    `NT_STATUS_ACCESS_DENIED` 错误确认 “private” 共享需要认证。匿名访问被拒绝。

### 第 4 步：针对 IPC$ 测试凭据

!!! kali "针对 IPC$ 验证凭据"
    你从枚举工作中知道了用户名 `admin`。在尝试访问 private 共享之前，先针对 IPC$ 验证凭据。针对 IPC$ 测试能把 “这些凭据是否有效？” 和 “这个用户是否有权访问那个共享？” 两个问题分开。

    ```bash
    smbclient //<target_ip>/IPC$ -U admin%password -c 'exit'
    ```

    `-c 'exit'` 标志告诉 smbclient 连接、运行 `exit` 命令并立即断开。如果没看到错误，凭据就是有效的。如果看到 `NT_STATUS_LOGON_FAILURE`，则用户名或口令错误。

### 第 5 步：连接到 private 共享

!!! kali "使用凭据连接到 private 共享"
    既然你已确认凭据可用，现在连接到受保护的共享：

    ```bash
    smbclient //<target_ip>/private -U admin%password
    ```

    你应该会看到 `smb: \>` 提示符，确认已认证访问该共享。

### 第 6 步：列出并下载 Flag

!!! kali "列出并下载 Flag 文件"
    列出共享的内容：

    ```
    smb: \> ls
    ```

    你应该会在列表中看到 `flag.txt`。下载它：

    ```
    smb: \> get flag.txt
    ```

    退出会话：

    ```
    smb: \> exit
    ```

### 第 7 步：读取 Flag

!!! kali "读取下载的 Flag"
    在你的本地机器上读取下载的文件：

    ```bash
    cat flag.txt
    ```

    Flag 的格式为 `OCR{<flag_here>}`。

    复制它，粘贴到平台上的**提交 Flag**表单中并点击**提交**。

---

### 记录你的发现

> **匿名访问尝试结果：**
>
> ```
> (paste the NT_STATUS error you received here)
> ```
>
> **IPC$ 凭据测试结果：**
>
> ```
> (paste the output here; success or failure)
> ```
>
> **已认证的共享列表：**
>
> ```
> (paste the output of ls from the private share)
> ```
>
> **Flag：**
>
> ```
> (paste the flag here)
> ```

---

## 分析问题

花点时间思考这些问题。它们会强化你每一步操作背后的概念。

**1. 你在尝试 private 共享之前先针对 IPC$ 测试了凭据。为什么 IPC$ 是测试凭据的好目标？**

??? note "显示答案"

    IPC$ 存在于每一台 Windows 和 Samba 服务器上。如果针对 IPC$ 认证成功，你就知道这对凭据在整个系统范围内有效。之后你可以拿这些凭据去尝试每一个其他共享，而无需担心特定于共享的权限。针对数据共享的失败可能意味着凭据不对，也可能意味着权限不足；IPC$ 消除了这种歧义。

**2. 错误 `NT_STATUS_LOGON_FAILURE` 不区分用户名错误和口令错误。为什么这是一项安全特性？**

??? note "显示答案"

    如果服务器告诉你 “用户名正确但口令错误”，攻击者就可以通过尝试随机口令来枚举有效用户名。通过对两种情况返回相同的错误，服务器阻止了通过登录过程进行用户名枚举。攻击者必须同时猜出用户名和口令，而不能一个个地试。

**3. admin 的口令是 “password”；字面上就是世界上最常见的口令。关于 FinanceCorp 的口令策略，这告诉了你什么？**

??? note "显示答案"

    不存在有效的口令策略。没有最小长度要求能拦住 “password”。也没有复杂性要求（大写字母、数字、特殊字符）能拦住它。没有针对常见口令列表的检查。一个可轻易猜到的管理员口令是报告中的严重发现；该组织需要强制口令复杂性、最小长度，最好还要有已知常见口令的黑名单。

---

## 关键要点

- `smbclient -U user%password` 使用内联凭据认证到 SMB 共享
- 始终先针对 IPC$ 测试凭据；它存在于每个系统上，能无歧义地验证这对凭据
- NT_STATUS 错误码会泄露认证尝试的相关信息，包括账户是否被锁定、禁用或过期
- 弱凭据（admin/password）是真实评估中最常见的漏洞；它们不需要任何漏洞利用，也不需要特殊工具
- 一次测试一个口令可行，但很慢。下一个练习通过循环测试多个口令来扩大规模。
