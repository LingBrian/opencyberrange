# 练习 8.2：跨服务凭据复用

## 开始之前

跨服务凭据复用测试需要能够访问同一目标上的多种协议。在开始之前，请确认你的 Kali Linux 虚拟机（VM）已通过 WireGuard VPN 隧道连接到 OpenCyberRange 网络。通过 ping 实验仪表盘上显示的目标 IP 地址来验证连通性。

请确保你的 Kali 虚拟机上已安装以下工具：

- `nmap`，用于端口扫描和服务检测
- `crackmapexec`，用于多协议凭据验证
- `smbclient`，用于枚举 SMB（Server Message Block，服务器消息块）共享
- `xfreerdp`，用于建立 RDP（Remote Desktop Protocol，远程桌面协议）连接
- `sshpass` 与 `ssh`，用于自动化 SSH（Secure Shell，安全外壳）登录

## 场景

你正在继续练习 8.1 中的 FinanceCorp 渗透测试。James Mitchell 想知道此前发现的 SMB 凭据；`admin:password123`；是否也能访问同一主机上的其他服务。目标服务器运行三个服务：445 端口上的 SMB、3389 端口上的 RDP，以及 22 端口上的 SSH。如果同一套凭据能在多个服务上生效，该组织面临的横向移动风险会显著升高。

你的任务是逐个服务验证这套凭据，记录哪些服务接受它们，并获取存放在目标文件系统上的 Flag。

## 你的目标

每个目标对应跨服务凭据复用评估中的一个阶段。

1. 扫描目标，确认 SMB、RDP 和 SSH 正在运行
2. 使用 CrackMapExec（CME）对 SMB 测试这套凭据
3. 使用 CME 对 RDP 测试这套凭据
4. 枚举 SMB 共享，确认文件级访问权限
5. 通过 SSH 连接并从 `/home/admin/flag.txt` 获取 Flag
6. 记录凭据有效的所有服务

---

## 背景：跨服务凭据复用

当同一个用户名与口令组合能够访问目标上的多个服务或协议时，就存在跨服务凭据复用。用户和管理员常常为了省事在不同系统间重复使用口令，从而形成一条访问链，攻击者在横向移动时正是利用这条链。

横向移动是指在获得初始立足点之后，在网络内部扩大访问范围的过程。当一组凭据就能解锁同一主机上的 SMB、RDP 和 SSH 时，攻击者可以选择对其目标最有利的协议；通过 SMB 外带文件、通过 RDP 获得交互式桌面，或者通过 SSH 获得命令行控制。

```mermaid
flowchart TD
    A["已发现的<br/>凭据"] --> B["测试 SMB<br/>445 端口"]
    A --> C["测试 RDP<br/>3389 端口"]
    A --> D["测试 SSH<br/>22 端口"]
    B --> E["访问<br/>文件共享"]
    C --> F["远程<br/>桌面"]
    D --> G["命令行<br/>访问"]
    E --> H["横向<br/>移动"]
    F --> H
    G --> H

    style A fill:#4a90d9,stroke:#333,color:#fff
    style B fill:#6aaa64,stroke:#333,color:#fff
    style C fill:#6aaa64,stroke:#333,color:#fff
    style D fill:#6aaa64,stroke:#333,color:#fff
    style E fill:#e8a735,stroke:#333,color:#fff
    style F fill:#e8a735,stroke:#333,color:#fff
    style G fill:#e8a735,stroke:#333,color:#fff
    style H fill:#d9534f,stroke:#333,color:#fff
```

组织通过为每个服务设置不同的口令、集中式身份管理以及多因素认证（MFA）来缓解凭据复用。渗透测试人员会记录复用凭据成功的每一个服务，以说明暴露的范围。

## 工具入门：CrackMapExec

CrackMapExec（CME）是一款后渗透工具，专为跨多种协议快速验证凭据而设计。CME 为 SMB、RDP、SSH、WinRM 及其他服务提供统一接口，不必再用各协议专用工具逐个手工测试服务。

下表介绍了本练习中用到的核心 CME 操作。

| 操作 | 命令 | 说明 |
|-----------|---------|-------------|
| 测试 SMB 凭据 | `crackmapexec smb <target_ip> -u admin -p password123` | 对 SMB 进行认证 |
| 测试 RDP 凭据 | `crackmapexec rdp <target_ip> -u admin -p password123` | 对 RDP 进行认证 |
| 测试 SSH 凭据 | `crackmapexec ssh <target_ip> -u admin -p password123` | 对 SSH 进行认证 |

CME 的输出使用带颜色的指示符来报告结果。绿色的 `[+]` 标记表示认证成功。红色的 `[-]` 标记表示认证失败。某些协议会显示额外上下文；例如，当账户在目标上具有管理员权限时，SMB 结果中可能包含 `(Pwn3d!)`。

```
SMB   <target_ip>  445  TARGET  [+]  admin:password123 (Pwn3d!)
RDP   <target_ip>  3389 TARGET  [+]  admin:password123
```

统一的语法让 CME 在“用一套凭据测多个服务”或“用多套凭据测一个服务”时都很高效。渗透测试人员使用 CME 快速梳理整个网段中哪些账户能访问哪些服务。

## 操作步骤

### 第 1 步：启动练习

打开 OpenCyberRange 仪表盘，从凭据复用赛道启动练习 8.2。等待环境报告就绪状态，并记下目标 IP 地址。操作步骤中的所有命令都使用这个目标 IP。

!!! kali "确认与目标的连通性"
    向实验仪表盘上显示的目标 IP 发送 ping，以确认 VPN 链路是通的。

    ```bash
    ping -c 3 <target_ip>
    ```

### 第 2 步：扫描 22、445 和 3389 端口

!!! kali "扫描 22、445 和 3389 端口"
    对三个目标端口运行一次 Nmap 服务版本扫描，确认哪些服务正在运行。

    ```bash
    nmap -sV -p 22,445,3389 <target_ip>
    ```

    输出应当显示三个端口全部开放。请记下 SSH、SMB 和 RDP 的服务横幅；每个横幅都提供版本信息，可能与漏洞研究相关。在进入凭据测试之前，先确认三个服务都可访问。

### 第 3 步：使用 CrackMapExec 在 SMB 上验证凭据

!!! kali "使用 CrackMapExec 在 SMB 上验证凭据"
    使用 CME 对 SMB 服务测试凭据 `admin:password123`。

    ```bash
    crackmapexec smb <target_ip> -u admin -p password123
    ```

    在输出中寻找 `[+]` 指示符。成功的结果确认这些凭据对 SMB 认证有效。注意输出中是否包含 `(Pwn3d!)`，它表示在目标上具有管理员级访问权限。

### 第 4 步：使用 CrackMapExec 在 RDP 上验证凭据

!!! kali "使用 CrackMapExec 在 RDP 上验证凭据"
    对 RDP 服务测试同一套凭据。

    ```bash
    crackmapexec rdp <target_ip> -u admin -p password123
    ```

    `[+]` 结果确认 RDP 服务也接受同一组凭据。SMB 与 RDP 之间的凭据复用意味着攻击者既能访问目标上的文件共享，也能获得完整的图形桌面会话。

!!! kali "启动交互式 RDP 会话"
    你也可以选择用 `xfreerdp` 启动一个交互式会话，以验证 RDP 连接。

    ```bash
    xfreerdp /v:<target_ip> /u:admin /p:password123 /cert:ignore
    ```

    确认访问成功后关闭该 RDP 会话；Flag 将在后续步骤中通过 SSH 获取。

### 第 5 步：枚举 SMB 共享

!!! kali "枚举 SMB 共享"
    使用 `smbclient` 列出可用的共享，并确认这些凭据能提供文件级访问权限。

    ```bash
    smbclient -L //<target_ip> -U admin%password123
    ```

    检查共享列表中是否有非默认共享。像在练习 8.1 中那样，连接到每个共享并检查其内容。SMB 枚举确认了凭据复用同样延伸到文件共享访问。

### 第 6 步：通过 SSH 连接获取 Flag

!!! kali "通过 SSH 连接获取 Flag"
    使用 `sshpass` 认证到 SSH 服务，并读取位于 `/home/admin/flag.txt` 的 Flag 文件。

    ```bash
    sshpass -p 'password123' ssh -o StrictHostKeyChecking=no admin@<target_ip> 'cat /home/admin/flag.txt'
    ```

    该命令以 `admin` 身份完成认证，读取 Flag 文件，并把 `OCR{...}` Flag 值打印到你的终端。请按显示的原始内容完整复制 Flag。`-o StrictHostKeyChecking=no` 标志为实验环境跳过了主机密钥验证提示；不要在生产评估中使用该选项。

---

### 记录你的发现

记录所有凭据测试结果，以及接受这些凭据的服务。

> **我的 Nmap 输出：**
>
> ```
> (paste your nmap output here)
> ```
>
> **我发现开放的端口：**
>
> | 端口 | 服务 |
> |------|---------|
> |      |         |
>
> **CrackMapExec 结果：**
>
> | 协议 | 端口 | 结果 | 指示符 |
> |----------|------|--------|-----------|
> | SMB      | 445  |        |           |
> | RDP      | 3389 |        |           |
>
> **Flag 值：**
>
> ```
> (paste the flag here)
> ```

---

### 第 7 步：解读结果

凭据对 `admin:password123` 获得了同一主机上三个独立服务的访问权限：SMB、RDP 和 SSH。每个服务提供不同类型的访问；文件共享、图形桌面和命令行 Shell；每一个都代表攻击者可以利用的独立攻击路径。

跨服务凭据复用放大了单组已泄露凭据的影响。发现一个有效登录的攻击者可以跨协议横向切换，为数据外带、持久化或提权选择最有效的通道。这一发现表明 FinanceCorp 缺少按服务划分的凭据隔离，且口令复用是一个系统性问题。

### 第 8 步：找到并提交 Flag

回到 OpenCyberRange 仪表盘，把 `OCR{...}` Flag 粘贴到练习 8.2 的提交字段中。验证成功即确认你已通过 SSH 完成认证，并从目标文件系统获取了 Flag。

---

## 分析问题

逐题作答，加深你对跨服务凭据复用的理解。

**1. 为什么跨服务凭据复用比单服务凭据暴露更危险？**

??? note "显示答案"

    单个服务被攻陷，只会把攻击者限制在一种访问类型上。跨服务复用成倍扩大了攻击面；同一套凭据解锁文件共享、远程桌面和命令行 Shell。攻击者可以选择最贴合其目标的协议，而防御方必须同时在每一个受影响的服务上收回访问权限，才能控制住这次失陷。

**2. 与逐个手工测试各服务相比，CrackMapExec 提供了哪些优势？**

??? note "显示答案"

    CME 提供统一的命令行界面，用于对多种协议测试凭据，无需在协议专用工具之间来回切换。渗透测试人员可以用一致的语法在 SMB、RDP、SSH 及其他服务上验证同一组凭据。CME 还支持使用用户名和口令列表进行批量测试，因此在整段网络范围内做大规模凭据审计时十分高效。

**3. 你会向 FinanceCorp 建议哪些修复措施？**

??? note "显示答案"

    首要建议是为每个服务和每个用户账户强制使用不同的口令。FinanceCorp 应当部署带 MFA 的集中式身份提供方，防止口令复用带来跨服务访问。服务账户应当遵循最小权限原则，每个账户只授予所必需的最少服务范围。定期的凭据审计与口令轮换策略可以缩短凭据泄露后的暴露窗口。

---

## 关键要点

在多个服务间复用同一套凭据，会创造出一条攻击者用来扩大访问范围的横向移动路径。一个泄露的口令若在 SMB、RDP 和 SSH 上都有效，就等于给攻击者三条与目标系统交互的不同通道。

CrackMapExec 通过提供单一工具来测试多种协议，精简了凭据验证流程。输出中的 `[+]` 与 `[-]` 指示符会即时反馈哪些服务接受所测试的凭据，从而免去了用各协议专用客户端手工连接的需要。

有效的修复既需要技术控制，也需要组织层面的策略。按服务区分的唯一凭据、集中式身份管理、MFA 以及定期口令审计，都能降低跨服务凭据复用的风险。

练习 8.3 把凭据复用测试扩展到多台主机，探讨已泄露的凭据如何支撑在整个网段内的移动。
