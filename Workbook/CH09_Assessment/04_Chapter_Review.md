# 第 9 章：复习

## 你学到了什么

在三个实验的过程中，你从匿名网络枚举一路走到一套完整的渗透测试方法论。练习 9.1 演示了访客访问和 HTTP 配置错误如何让你在没有任何凭据的情况下提取数据。练习 9.2 展示了如何通过 CrackMapExec 的凭据复用测试，用一套凭据攻陷多个服务。练习 9.3 把空会话枚举、凭据攻击和结构化文档记录组合成一次完整的渗透测试，与专业委托项目的工作方式一致。

本章把 Windows 路径中的每一项技术；端口扫描、服务枚举、SMB 侦察、凭据测试和多协议利用；汇集成一套可复现的评估方法论。从未经认证的访问，到已认证的利用，再到完整的渗透测试，这条进阶路线反映了真实评估如何从初始侦察逐步升级到完全攻陷。

## 你经历的进阶

每个实验都在上一个实验的技能之上增加复杂度并引入新技术：

```mermaid
graph LR
    A["9.1 Windows 网络<br/>评估"] --> B["9.2 多服务<br/>利用"]
    B --> C["9.3 完整的<br/>渗透测试"]

    style A fill:#4a90d9,color:#fff
    style B fill:#e8a735,color:#fff
    style C fill:#6aaa64,color:#fff
```

| 练习 | 你练习了什么 | 新增的关键技能 |
|-----|-------------------|-----------------|
| 9.1 | 访客 SMB 访问、HTTP Flag 获取 | 未经认证的评估；无需凭据 |
| 9.2 | 跨 SMB、SSH、RDP 的凭据测试 | 使用 CrackMapExec 进行多协议利用 |
| 9.3 | 空会话、凭据复用、完整方法论 | 从侦察到报告的完整渗透测试 |

---

## 自我评估

在不回看操作步骤的情况下回答下列问题。如果哪道题卡住了，先回顾那个实验再继续。

**1.** 要执行一次带默认脚本的完整服务扫描，你会使用哪些 Nmap 标志？

> &nbsp;
>
> &nbsp;

**2.** 如何使用 smbclient 通过空会话列出 SMB 共享？

> &nbsp;
>
> &nbsp;

**3.** 哪条 CrackMapExec 命令会在目标上把凭据 `admin:password123` 在 SSH 上测试？

> &nbsp;
>
> &nbsp;

**4.** CrackMapExec 输出中的 `(Pwn3d!)` 指示符是什么意思？

> &nbsp;
>
> &nbsp;

**5.** SMB 配置 `map to guest = Bad User` 有什么作用，为什么它是一项安全风险？

> &nbsp;
>
> &nbsp;

**6.** 按顺序说出渗透测试方法论的六个阶段。

> &nbsp;
>
> &nbsp;

---

## 命令速查表

把下面这份参考资料放在手边，供评估和后续实验使用。

| 命令 | 作用 |
|---------|-------------|
| `nmap -sV -sC <target>` | 带版本检测和默认脚本的完整端口扫描 |
| `smbclient -L //<target> -N` | 使用空会话列出 SMB 共享 |
| `smbclient //<target>/<share> -N` | 使用空会话连接到共享 |
| `smbclient -L //<target> -U user%pass` | 使用已认证凭据列出共享 |
| `smbmap -H <target>` | 映射共享权限（匿名） |
| `smbmap -H <target> -u user -p pass` | 映射共享权限（已认证） |
| `enum4linux -a <target>` | 完整的 SMB/RPC 枚举（用户、共享、组、策略） |
| `crackmapexec smb <target> -u user -p pass` | 在 SMB 上测试凭据 |
| `crackmapexec ssh <target> -u user -p pass` | 在 SSH 上测试凭据 |
| `crackmapexec rdp <target> -u user -p pass` | 在 RDP 上测试凭据 |
| `curl http://<target>/flag.txt` | 从 HTTP 服务器获取文件 |
| `ssh user@<target>` | 通过 SSH 连接到目标 |

---

## 串联知识点：接下来是什么

你已完成 Windows 评估路径。在九章之中，你从扫描单个端口一路走到跨多个服务执行一次完整的渗透测试。你构建的技能；端口扫描、服务枚举、SMB（Server Message Block，服务器消息块）侦察、凭据攻击、LDAP（Lightweight Directory Access Protocol，轻量目录访问协议）枚举、RDP（Remote Desktop Protocol，远程桌面协议）利用、WinRM（Windows Remote Management，Windows 远程管理）访问、凭据复用和结构化评估方法论；构成了你将要执行的每一次渗透测试的基础。

Linux 路径把类似的方法论应用到 Linux 特有的服务上。SSH（Secure Shell，安全外壳）枚举、认证攻击和后期利用技术使用了许多你已经熟悉的工具（Nmap、CrackMapExec、SSH），但针对的是不同的服务配置和文件系统布局。Web 路径介绍基于 HTTP 的漏洞，例如目录遍历、命令注入和不安全的 API 端点。网络路径涵盖使用 tcpdump 和 Wireshark 这类数据包捕获工具进行的流量分析。

每条路径都建立在同一套核心方法论之上：扫描、枚举、识别漏洞、利用、记录。工具和协议会变，但方法不变。

---

## 自我评估答案

**1.** `nmap -sV -sC <target>`：`-sV` 标志启用服务版本检测，`-sC` 运行 Nmap 的默认 NSE 脚本以获取额外枚举信息。

**2.** `smbclient -L //<target> -N`：`-L` 标志列出共享，`-N` 发送空会话（不带口令）。

**3.** `crackmapexec ssh <target> -u admin -p password123`：`ssh` 关键字告诉 CME 针对 22 端口上的 SSH 服务进行测试。

**4.** `(Pwn3d!)` 指示符意味着该已认证账户在目标上具有本地管理员权限。管理员访问允许执行命令、转储凭据并完全控制系统。

**5.** `map to guest = Bad User` 这个设置把使用无效用户名的认证尝试映射到访客账户，而不是拒绝它们。服务器从不对未知用户返回认证失败；它静默地授予访客级访问。该设置之所以是安全风险，是因为它允许任何人用任意用户名连接并获得访客权限，实际上禁用了用户名验证。

**6.** 六个阶段是：（1）侦察，（2）枚举，（3）漏洞识别，（4）利用，（5）后期利用，（6）报告。每个阶段产出的结果都会输入下一个阶段，跳过阶段会导致发现不完整。
