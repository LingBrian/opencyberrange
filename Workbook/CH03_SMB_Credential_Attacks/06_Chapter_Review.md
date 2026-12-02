# 第 3 章：回顾

## 你学到了什么

经过五个实验，你从手动测试单个口令，进步到执行一条完整的多用户凭据攻击链。你学会了用 smbclient 认证到 SMB、编写 bash 循环进行自动化测试、使用 CrackMapExec 进行专业级暴力破解、把枚举与利用结合起来，以及执行完整的七阶段 SMB 攻击工作流。在此过程中，你明白了为什么在现代 SMB 环境中 CrackMapExec 优于 Hydra。

## 你的进阶路线

每个实验都为你的凭据攻击能力增加了一个新层次：

```mermaid
graph LR
    A["3.1 手动测试"] --> B["3.2 Bash 循环"]
    B --> C["3.3 CrackMapExec"]
    C --> D["3.4 枚举 + 暴力破解"]
    D --> E["3.5 完整攻击"]

    style A fill:#4a90d9,color:#fff
    style E fill:#6aaa64,color:#fff
```

| 练习 | 新增内容 | 为什么重要 |
|-----|---------------|----------------|
| 3.1 | 手动凭据测试 | 学会了 SMB 认证语法和 NT_STATUS 代码 |
| 3.2 | Bash 循环测试 | 针对一个用户自动测试多个口令 |
| 3.3 | CrackMapExec 暴力破解 | 支持 SMBv2/v3 的专业工具 |
| 3.4 | 枚举 + 暴力破解 | 两阶段攻击链；先发现用户，再攻击 |
| 3.5 | 完整凭据攻击 | 从侦察到利用的完整七阶段工作流 |

## 自我评估

在不回看操作步骤的情况下回答以下问题。如果卡住了，那个主题就值得复习。

**1.** 哪个 smbclient 标志可以随用户名内联提供口令？

> &nbsp;
>
> &nbsp;

**2.** `NT_STATUS_LOGON_FAILURE` 告诉了你什么，又没有告诉你什么？

> &nbsp;
>
> &nbsp;

**3.** 口令喷洒和暴力破解有什么区别？

> &nbsp;
>
> &nbsp;

**4.** 为什么在现代 SMB 目标上 CrackMapExec 比 Hydra 更受青睐？

> &nbsp;
>
> &nbsp;

**5.** CrackMapExec 中的 `--continue-on-success` 标志有什么作用？

> &nbsp;
>
> &nbsp;

**6.** 为什么在尝试凭据攻击之前应当先枚举用户名？

> &nbsp;
>
> &nbsp;

**7.** 列出完整 SMB 攻击链的七个阶段。

> &nbsp;
>
> &nbsp;

## 命令速查表

在工作簿剩余部分随时备好以下参考。这些命令涵盖了本章的每一项技术。

| 命令 | 作用 |
|---------|-------------|
| `smbclient //<target>/share -U user%pass` | 使用内联凭据认证到 SMB 共享 |
| `smbclient //<target>/IPC$ -U user%pass -c 'exit'` | 针对 IPC$ 测试凭据（凭据验证） |
| `for pass in ...; do smbclient ...; done` | 用于多口令测试的 Bash 循环 |
| `while read pass; do ...; done < passwords.txt` | 从文件测试口令 |
| `crackmapexec smb <target> -u user -p wordlist.txt` | 使用 CrackMapExec 对单个用户暴力破解 |
| `crackmapexec smb <target> -u users.txt -p wordlist.txt` | 对多个用户暴力破解 |
| `crackmapexec smb <target> -u user -p pass --shares` | 认证后列出可访问的共享 |
| `crackmapexec smb <target> ... --continue-on-success` | 找到有效凭据后继续测试 |
| `rpcclient -U "" -N <target> -c 'enumdomusers' \| grep -oP 'user:\[\K[^\]]+' > users.txt` | 把用户名提取到文件 |

## 融会贯通：接下来是什么

你现在已经能为 SMB；Windows 的文件共享协议；发现凭据。但 SMB 只是 Windows 机器上的一个服务。你在第 1 章的 Nmap 扫描也发现了 RDP（3389 端口）。第 4 章会把同样的侦察与凭据测试方法论应用到远程桌面协议上。工具会变；你将使用 `xfreerdp` 而不是 `smbclient`；但工作流保持不变：发现服务、尽你所能地枚举、测试凭据以获取访问权限。

---

## 自我评估答案

**1.** `%` 分隔符：`-U user%password` 以内联方式提供口令。例如：`smbclient //target/share -U admin%password`。

**2.** 它告诉你凭据无效。它没有告诉你究竟是用户名错了、口令错了，还是两者都错了；这是有意为之，以防止通过登录过程进行用户名枚举。

**3.** 口令喷洒用一个口令测试许多用户（更安全，可避免锁定）。暴力破解用许多口令测试一个用户（对单个目标更快，锁定风险更高）。

**4.** Hydra 的 SMB 模块只支持 SMBv1，而现代系统已禁用 SMBv1。CrackMapExec 原生支持 SMBv2/v3，并提供额外的认证后能力。

**5.** 默认情况下，CrackMapExec 在找到第一组有效凭据后就会停止。`--continue-on-success` 会继续测试所有剩余的组合，当多个用户可能拥有弱口令时，这一点至关重要。

**6.** 枚举消除了猜测。用口令列表测试已知用户名，比同时猜测两者要高效得多。它还能确保你不会漏掉像服务账户（svc_*）这样可能拥有提升权限的账户。

**7.** （1）服务发现，（2）共享枚举，（3）匿名访问测试，（4）空会话枚举，（5）用户名提取，（6）凭据攻击，（7）已认证访问与数据获取。
