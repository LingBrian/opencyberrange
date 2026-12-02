# 练习 3.3：单用户暴力破解

## 开始之前

你在练习 3.2 中的 bash 循环在约 10 秒内测试了 8 个口令。想象一下测试 1,000 个。或者 1,400 万个（rockyou.txt 的规模）。Bash 循环无法扩展。本次练习介绍 **CrackMapExec**：SMB 凭据攻击的标准工具。它更快、输出更清晰，而且——至关重要的是——支持 SMBv2 和 SMBv3，而 Hydra 不支持。

## 场景

James Mitchell 查看了你在练习 3.2 中的 bash 循环结果，想看到专业级的工具。目标上仍然有一个名为 “private” 的 SMB 共享需要认证，你仍然怀疑用户名是 `admin`。这一轮，你将使用 CrackMapExec——一个专为网络凭据测试打造、原生处理现代 SMB 的工具——而不是手工编写的 bash 脚本。

## 你的目标

- 使用 CrackMapExec 对单个用户执行自动化的 SMB 暴力破解攻击
- 理解为什么 Hydra 无法用于现代 SMB 目标
- 发现 “private” 共享的有效凭据
- 获取 Flag

---

## 背景：自动化暴力破解攻击

暴力破解攻击会针对目标系统地测试列表中的每个口令。不同于练习 3.1 和 3.2 中的手动和半自动方法，真正的暴力破解攻击依赖专用工具来处理这种规模。

暴力破解攻击能否成功取决于三个因素：

- **字典质量**：口令必须在你列表中，否则你永远找不到它
- **目标口令策略**：复杂性要求会降低简单口令奏效的概率
- **账户锁定设置**：许多系统在一定次数的失败尝试后锁定账户，彻底终结你的攻击

**为什么用专用工具而不是 bash 脚本：**

你在练习 3.2 中的 bash 循环奏效了，但它有实实在在的局限。它为每次尝试都启动一个新的 `smbclient` 进程，没有连接复用、没有重试处理，输出解析也很粗糙。专用工具通过连接池、协议感知的重试逻辑、清晰的输出格式和多协议支持解决了这一切。

**Hydra 与 CrackMapExec：一个关键区别：**

Hydra 是大多数教程中出现的经典暴力破解工具。然而，它的 SMB 模块只支持 SMBv1。SMBv1 已被 Microsoft 弃用，并且出于安全原因在这些实验目标上（以及越来越多地生产环境中）被禁用。CrackMapExec（CME）原生支持 SMBv2 和 SMBv3；它是 SMB 凭据测试的现代替代品。

| 特性 | Hydra | CrackMapExec |
|---------|-------|--------------|
| SMBv1 | 是 | 是 |
| SMBv2/v3 | 否 | 是 |
| 输出格式 | 基础 | 彩色、清晰 |
| 认证后操作 | 否 | 是（共享、转储哈希） |
| 多目标 | 是 | 是 |

如果你只从这张表里记住一件事：**Hydra 无法认证到 SMBv2/v3 目标。** 如果你的目标禁用了 SMBv1，Hydra 会静默失败或抛出协议错误。CrackMapExec 不会。

---

## 工具入门：`crackmapexec`

CrackMapExec（常简称为 CME）是一个后利用与凭据测试框架。你给它一个协议、一个目标和要尝试的凭据。其余的它来处理。

**基本语法：**

```bash
crackmapexec smb <target_ip> -u admin -p wordlist.txt
```

**标志：**

| 标志 | 用途 |
|------|---------|
| `smb` | 要攻击的协议 |
| `-u` | 单个用户名（或 `-u users.txt` 表示文件） |
| `-p` | 单个口令（或 `-p wordlist.txt` 表示文件） |
| `--continue-on-success` | 找到有效凭据后继续测试 |
| `--shares` | 认证成功后列出可访问的共享 |

**解读输出：**

CrackMapExec 会给每次尝试加上状态指示符作为前缀：

- `[-]`：失败的尝试。凭据被拒绝。
- `[+]`：找到有效凭据。认证成功。

**示例输出：**

```
SMB  <target>  445  WIN-DC01  [-] WORKGROUP\admin:password
SMB  <target>  445  WIN-DC01  [-] WORKGROUP\admin:admin123
SMB  <target>  445  WIN-DC01  [+] WORKGROUP\admin:qwerty
```

`[+]` 行会告诉你生效的确切用户名和口令组合。默认情况下，CrackMapExec 在第一次成功认证后停止。

---

## 操作步骤

### 第 1 步：启动练习

在浏览器中打开平台并启动练习环境。

- 导航到 **练习** → **SMB 凭据攻击** → **Level 3**
- 在 “单用户暴力破解” 上点击**启动**
- 等待状态变为**运行中**
- 记下活动实验视图中显示的**目标 IP**

### 第 2 步：创建字典

你需要一个包含待测口令的字典文件。用常见口令创建一个。

!!! kali "创建小型口令字典"
    这个 heredoc 会在你的 Kali 机器上把九个常见口令写入 `wordlist.txt`，每行一个。

    ```bash
    cat > wordlist.txt << 'EOF'
    password
    admin
    admin123
    qwerty
    123456
    Password123
    password123
    letmein
    welcome
    EOF
    ```

    heredoc 会创建一份小而精准的列表。在真实项目中，字典可以包含数百万个条目。这里的目标是在扩大规模之前理解这个工具。

### 第 3 步：运行 CrackMapExec

对目标发起暴力破解攻击。

!!! kali "使用 CrackMapExec 暴力破解 admin 用户"
    把 `<target_ip>` 替换为活动实验视图中显示的 IP。CrackMapExec 会遍历你字典中的每个口令，尝试以 `admin` 身份针对 445 端口上的 SMB 服务进行认证。

    ```bash
    crackmapexec smb <target_ip> -u admin -p wordlist.txt
    ```

    运行过程中观察输出；你会看到每次失败尝试对应的 `[-]` 行。

### 第 4 步：读取输出

在输出中寻找 `[+]` 行。它应当显示：

```
SMB  <target_ip>  445  FINANCECORP  [+] WORKGROUP\admin:qwerty
```

口令 `qwerty` 是一种键盘模式；标准键盘左上排的六个字母。它始终是全球最常用的口令之一。

### 第 5 步：验证凭据

现在使用发现的凭据访问 “private” 共享。

!!! kali "使用 smbclient 认证到 private 共享"
    `-U admin%qwerty` 语法以内联方式提供用户名和口令，这样 smbclient 就不会提示输入。

    ```bash
    smbclient //<target_ip>/private -U admin%qwerty
    ```

    你应该会看到 `smb: \>` 提示符，确认凭据有效且共享可访问。

### 第 6 步：下载 Flag

在 SMB 会话内，下载 Flag 文件。

!!! kali "从 SMB 会话下载 Flag"
    在 `smb: \>` 提示符下运行这些命令。`get` 命令把 `flag.txt` 从共享复制到你当前的 Kali 目录，然后 `exit` 关闭会话。

    ```
    smb: \> get flag.txt
    smb: \> exit
    ```

### 第 7 步：读取 Flag

回到你正常的终端提示符，读取该文件。

!!! kali "读取下载的 Flag"
    下载的 `flag.txt` 现在位于你的 Kali 工作目录中。

    ```bash
    cat flag.txt
    ```

    你应该会看到 `OCR{<flag_here>}` 格式的 Flag。

把它粘贴到平台上的**提交 Flag**表单中并点击**提交**。

### 第 8 步（可选）：了解 Hydra 为何失败

想亲自了解 Hydra 的限制，试着用 Hydra 运行同样的攻击。

!!! kali "用 Hydra 尝试同样的暴力破解"
    把同样的用户名和字典交给 Hydra 的 SMB 模块，以便把结果与 CrackMapExec 对比。

    ```bash
    hydra -l admin -P wordlist.txt smb://<target_ip>
    ```

    观察输出。Hydra 要么抛出协议协商错误，要么完全无法认证。失败的原因是目标禁用了 SMBv1，而 Hydra 的 SMB 模块无法协商 SMBv2 或 SMBv3。这个结果不是你这一端的配置问题；它是该工具的根本性限制。

---

### 记录你的发现

> **CrackMapExec 完整输出：**
>
> ```
> (paste your output here)
> ```
>
> **发现的凭据：**
>
> | 用户名 | 口令 |
> |----------|----------|
> |          |          |
>
> **Hydra 对比（如果尝试了）：**
>
> ```
> (paste Hydra output here, if applicable)
> ```
>
> **如何提交：**在练习页面上按你恢复 Flag 时的原样输入，保留 `OCR{...}` 外层包裹。
>
> **Flag：** `__________________________`

---

## 分析问题

**1. CrackMapExec 在大约 2 秒内找到了口令。你在练习 3.2 中的 bash 循环对一份类似的列表花了大约 10 秒。是什么让 CrackMapExec 更快？**

??? note "显示答案"

    CrackMapExec 复用 SMB 连接、高效处理协议协商，并且用编译型语言编写，具有优化的网络 I/O。Bash 循环会为每次尝试启动一个新的 `smbclient` 进程，这意味着每测一个口令都要经历完整的进程创建、TCP 连接建立、SMB 协商、认证和拆除。CME 消除了其中大部分开销。

**2. 口令是 “qwerty”；一种键盘模式。你应当始终把哪一类口令纳入自定义字典？**

??? note "显示答案"

    键盘模式（qwerty、123456、zxcvbn）、默认凭据（admin/admin、admin/password）、季节性模式（Summer2024、Winter2024），以及公司特定模式（FinanceCorp2024、Finance123）。一份好的自定义字典会组合所有这些类别，而不是只依赖通用列表。

**3. 如果 FinanceCorp 禁用了 SMBv1（他们确实禁用了），而你只知道 Hydra，你会如何着手 SMB 凭据测试？**

??? note "显示答案"

    你需要找到替代工具。CrackMapExec 是现代 SMB 的标准答案。其他选项包括 Metasploit 的 `smb_login` 模块、使用 impacket 的 SMBConnection 库的自定义 Python 脚本，或 Medusa。更广泛的教训是：在投入时间进行一场永远不会成功的攻击之前，始终先确认你的工具支持目标的协议版本。

---

## 关键要点

- **CrackMapExec** 是现代系统上进行 SMB 凭据测试的标准工具
- Hydra 的 SMB 模块只支持 SMBv1；它会在 SMBv2/v3 目标上失败
- CrackMapExec 输出中的 `[+]` 表示找到了有效凭据；`[-]` 表示失败
- 口令 `qwerty` 是一种键盘模式；是最常见的口令类别之一
- 你暴力破解了一个用户。但如果你不知道用户名呢？下一个练习把第 2 章的用户枚举与本练习的暴力破解技术结合起来。
