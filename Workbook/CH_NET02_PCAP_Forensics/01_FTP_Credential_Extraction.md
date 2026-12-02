# 练习 2.1：FTP 凭据提取

## 开始之前

练习 2.1 是第二章 N2（PCAP 取证）的第一个练习。这里的工作流程与第一章 N1 不同。你不再用 `curl` 下载日志文件，而是 SSH 登录到一台分析工作站，抓包文件已经预先放在那里。然后你使用 tshark，也就是 Wireshark 的命令行版本，直接在终端里剖析流量。如果你完成过练习 1.2，你已经掌握了 tshark 的基础。本练习在这个基础上进一步做协议专用的过滤。

请确认你已经具备以下条件：

- [ ] 完成第一章 N1 的全部实验
- [ ] VPN 已连接并验证
- [ ] 本机已安装 tshark（`tshark --version`）
- [ ] 终端中可用 SSH 客户端

---

## 场景

MediCare 区域医院的入侵检测系统标记出医疗记录服务器上有异常的 FTP 活动。FTP 以明文传输凭据，这意味着任何捕获到网络流量的人都能直接从数据包里读出用户名和密码。IDS 告警提示可能已经发生了未授权访问。你的任务是分析捕获的流量，提取通过 FTP 传输的凭据，并确定攻击者在认证之后访问了哪些数据。

---

## 你的目标

- SSH 登录分析工作站并找到 PCAP 文件
- 用 tshark 在抓包中识别 FTP 认证流量
- 从 FTP 的 USER 和 PASS 命令中提取凭据
- 判断这次登录尝试是成功还是失败
- 识别认证之后访问了哪些文件
- 找到并提交 Flag

---

## 背景：为什么 FTP 很危险

FTP（文件传输协议）的历史可以追溯到 1971 年（RFC 114），它以明文传输一切内容：用户名、密码、命令和文件内容。与通过 SSH 建立隧道的 SFTP 不同，FTP 没有加密层。任何捕获客户端与服务器之间网络流量的人，都能直接从数据包中读出 FTP 凭据，和你敲进去的一模一样。

在医疗环境中，用 FTP 传输患者数据违反 HIPAA 合规要求，该法规要求受保护健康信息（PHI）在传输过程中必须加密。尽管如此，在尚未升级文件传输基础设施的组织里，老式 FTP 服务器依然很常见。

---

## 工具入门：tshark 中的 FTP 显示过滤器

由于这是第一个针对具体协议的 tshark 实验，下表列出了你在整个演练中会用到的显示过滤器。

| 过滤器 | 显示内容 |
|--------|---------------|
| `ftp` | 全部 FTP 控制通道流量 |
| `ftp.request.command == "USER"` | 客户端发送的用户名命令 |
| `ftp.request.command == "PASS"` | 客户端发送的密码命令 |
| `ftp.request.command == "RETR"` | 文件下载（取回）命令 |
| `ftp.response.code == 230` | 登录成功的响应 |
| `ftp.response.code == 530` | 登录失败的响应 |

FTP 响应码遵循一个规律：以 2 开头的表示成功，以 5 开头的表示永久失败。分析凭据时你最关心的是 230（用户已登录）和 530（登录不正确）这两个。

---

## 演练

### 步骤 1：启动练习并记下目标 IP

从 OpenCyberRange 平台启动实验，记下启动页上显示的目标 IP 地址。

### 步骤 2：SSH 登录分析工作站

!!! kali "连接到分析工作站"
    把 `<target_ip>` 换成启动页显示的地址。SSH 会话从你的 Kali 终端发起，登录后落在预置好的分析主机上。

    ```bash
    ssh analyst@<target_ip>
    ```

    出现提示时输入密码：`MediCare2024#`。你应该会进入 `/home/analyst` 目录。

### 步骤 3：找到 PCAP 文件

!!! target "确认抓包文件已经就位"
    在 SSH 会话连上之后，于分析工作站上运行。该列表在开始分析之前确认抓包文件存在。

    ```bash
    ls -lh /home/analyst/captures/
    ```

    你应该会在列表中看到 `medical-records-ftp.pcap`。

如果你更想在本机 Kali 上分析这个文件，请在另一个终端里用 SCP 复制它。

!!! kali "把抓包复制到 Kali（可选）"
    在全新的 Kali 终端里运行，不要在 SSH 会话内运行。文件会落在当前目录，供本地分析使用。

    ```bash
    scp analyst@<target_ip>:/home/analyst/captures/medical-records-ftp.pcap .
    ```

    本次演练中，其余所有命令都在分析工作站上直接运行。

### 步骤 4：查看协议概览

!!! target "获取协议层级概览"
    在分析工作站上运行。协议层级统计（`io,phs`）会按数据包数量和字节量列出 PCAP 中每种协议的分布。

    ```bash
    tshark -r captures/medical-records-ftp.pcap -q -z io,phs
    ```

    在输出中找 `ftp`，确认存在 FTP 控制通道流量。

### 步骤 5：找到成功的那次登录

!!! target "过滤出登录成功的响应"
    在分析工作站上运行。该过滤器挑出表示认证成功的那个 FTP 响应码。

    ```bash
    tshark -r captures/medical-records-ftp.pcap -Y "ftp.response.code == 230" \
      -T fields -e frame.number -e ftp.response.arg
    ```

    `ftp.response.code == 230` 过滤器捕获服务器以代码 230（用户已登录）响应的数据包，并显示帧号和响应文本。

---

**记录你的发现**

- 230 响应对应的帧号：_______________
- 服务器返回的响应文本：_______________

---

### 步骤 6：提取凭据

!!! target "提取每一组凭据"
    在分析工作站上运行。该过滤器拉出抓包中传输的所有 USER 和 PASS 命令，让你读到明文凭据。

    ```bash
    tshark -r captures/medical-records-ftp.pcap \
      -Y 'ftp.request.command == "USER" || ftp.request.command == "PASS"' \
      -T fields -e frame.number -e ftp.request.command -e ftp.request.arg
    ```

    输出会显示多组 USER/PASS。大多数后面跟着 530（登录失败）响应。有一组成功了。找出步骤 5 中 230 响应之前的那组凭据。

---

**记录你的发现**

- 成功的用户名：_______________
- 成功的密码（Flag）：_______________

| 帧号 | 命令 | 参数 | 结果 |
|-------|---------|----------|--------|
| | USER | | 530（失败） |
| | PASS | | 530（失败） |
| | USER | | 230（成功） |
| | PASS | | 230（成功） |

---

### 步骤 7：跟踪 TCP 流

要看到完整的 FTP 会话，包括攻击者登录之后做了什么，请跟踪包含成功登录的那条 TCP 流。

!!! target "找到成功登录对应的 TCP 流"
    在分析工作站上运行。流编号把成功的那次 FTP 会话中的所有数据包串在一起。

    ```bash
    tshark -r captures/medical-records-ftp.pcap -Y "ftp.response.code == 230" \
      -T fields -e tcp.stream
    ```

    记下返回的流编号；下一步的命令要用它。

!!! target "重建完整的 FTP 会话"
    在分析工作站上运行。把 `<stream>` 换成上一条命令返回的编号，即可把整段会话重组成可读形式。

    ```bash
    tshark -r captures/medical-records-ftp.pcap -q -z follow,tcp,ascii,<stream>
    ```

    在输出里找 `RETR` 命令，它会告诉你攻击者下载了哪个文件。`patient_records.db` 这个文件证实了数据从医疗记录服务器被外传。

---

## 分析问题

**1. 抓包中有多次失败的登录尝试，之后才出现成功的那次。都试过哪些用户名？这说明了攻击者的什么情况？**

> 失败的尝试使用了常见/默认用户名：admin、root、test、backup 和 ftp，全部返回响应码 530。这种模式符合暴力字典攻击或自动化扫描。成功登录使用的是 "medrecords"，这是本系统专用的账号，说明攻击者事先了解目标，或者此前做过侦察。

**2. 登录之后，攻击者下载了 `patient_records.db`。你会怎样用 tshark 找出所有被访问的文件？**

> 过滤 RETR 命令：`tshark -r captures/medical-records-ftp.pcap -Y 'ftp.request.command == "RETR"' -T fields -e ftp.request.arg`。该过滤器会显示每条 RETR（文件取回）命令对应的文件名。你还可以检查 `STOR`（上传）、`LIST`（目录列表）和 `DELE`（删除），以完整还原攻击者的活动。

**3. 传输敏感文件时，应该用什么协议取代 FTP？**

??? note "显示答案"

    SFTP（SSH 文件传输协议）或 SCP（安全复制）。两者都会加密整个会话，包括凭据和文件内容。FTPS（基于 TLS 的 FTP）是另一种选择，但部署得较少。在医疗领域，HIPAA 要求受保护健康信息在传输中加密；无论是否存在攻击者，未加密的 FTP 都属于合规违规。

---

## 关键要点

- FTP 以明文传输凭据和文件内容；一次抓包就能暴露一切，包括用户名、密码和传输的数据
- 响应码 230 表示登录成功，530 表示失败；针对这些代码做过滤，能快速找到重点、跳过噪声
- 你在这里使用的 tshark 流程（协议概览、宽泛过滤、收窄过滤、跟踪流）适用于分析任何协议，不只是 FTP
- 始终要查攻击者认证之后做了什么，而不只是凭据本身；RETR 命令暴露了数据外传
- 凡是涉及敏感数据的地方都应改用 SFTP 或 SCP 取代 FTP，尤其是在受 HIPAA 之类合规要求约束的环境中

---

*下一节：练习 2.2：SMTP 邮件分析*
