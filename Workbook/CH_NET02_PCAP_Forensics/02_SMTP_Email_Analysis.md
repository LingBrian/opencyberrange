# 练习 2.2：SMTP 邮件分析

## 开始之前

练习 2.1 介绍了用 SSH 加 tshark 来做针对具体协议的 PCAP 分析的工作流程。本练习把同样的方法用到 SMTP 上，也就是承载邮件流量的协议。

请确认你已经具备以下条件：

- [ ] 已完成练习 2.1（FTP 凭据提取）
- [ ] VPN 已连接并验证
- [ ] 本机已安装 tshark（`tshark --version`）
- [ ] 终端中可用 SSH 客户端

---

## 场景

MediCare 区域医院的数据防泄漏（DLP）系统标记了一封外发邮件，其中含有与患者数据相关的关键词。内部人员通过邮件外传数据是最常见的数据泄露途径之一：拥有合法访问权限的员工把敏感数据发到外部账号，从而绕过传统边界防御。你的任务是分析捕获到的 SMTP 流量，找出那封可疑邮件，并确定有哪些数据被发送到了外部。

---

## 你的目标

- SSH 登录分析工作站并获取 PCAP
- 识别抓包中所有的 SMTP 发件人和收件人
- 筛选出发往外部地址的邮件
- 重建那封可疑邮件并提取其中的内容
- 找到并提交 Flag

---

## 背景：SMTP 与邮件外传

SMTP（简单邮件传输协议）是用来发送邮件的协议。和 FTP 一样，未加密的 SMTP 以明文传输一切内容：发件人地址、收件人地址、主题和完整正文，任何捕获流量的人都能看到。

关键的 SMTP 命令：

- **MAIL FROM**：声明发件人的邮箱地址
- **RCPT TO**：声明收件人的邮箱地址
- **DATA**：表示邮件正文开始传输

外传的危险信号包括：内部账号向外部收件人（Gmail、ProtonMail、Yahoo）发信、主题行里出现敏感关键词，以及特权账号在正常通信模式之外发送数据。

---

## 工具入门：tshark 中的 SMTP 显示过滤器

| 过滤器 | 显示内容 |
|--------|---------------|
| `smtp` | 全部 SMTP 流量 |
| `smtp.req.command == "MAIL"` | 发件人地址（MAIL FROM） |
| `smtp.req.command == "RCPT"` | 收件人地址（RCPT TO） |
| `smtp.req.command == "DATA"` | 邮件正文的起点 |
| `smtp contains "keyword"` | 含有指定字符串的 SMTP 数据包 |

---

## 演练

### 步骤 1：启动练习并记下目标 IP

从 OpenCyberRange 平台启动实验，记下启动页上显示的目标 IP 地址。

### 步骤 2：SSH 登录分析工作站并获取 PCAP

!!! kali "连接到分析工作站"
    把 `<target_ip>` 换成启动页显示的地址。SSH 会话从你的 Kali 终端发起。

    ```bash
    ssh analyst@<target_ip>
    ```

    出现提示时输入密码：`MediCare2024#`。

如果你更想在本机分析这个文件，请另外用 SCP 复制它。

!!! kali "把抓包复制到 Kali（可选）"
    在全新的 Kali 终端里运行，不要在 SSH 会话内运行。文件会落在当前目录。

    ```bash
    scp analyst@<target_ip>:/home/analyst/captures/email-exfiltration.pcap .
    ```

### 步骤 3：查看协议概览

!!! target "获取协议与会话概览"
    在分析工作站上运行。协议层级确认存在 SMTP，TCP 会话汇总则显示谁在和谁通信。

    ```bash
    tshark -r captures/email-exfiltration.pcap -q -z io,phs
    tshark -r captures/email-exfiltration.pcap -q -z conv,tcp
    ```

    确认存在 SMTP 流量后再继续。

### 步骤 4：列出所有 SMTP 发件人和收件人

!!! target "列出所有 SMTP 数据包"
    在分析工作站上运行。宽泛的 `smtp` 过滤器会显示每个 SMTP 数据包及其源地址和目的地址，让你看清邮件流量的范围。

    ```bash
    tshark -r captures/email-exfiltration.pcap -Y "smtp" \
      -T fields -e frame.number -e ip.src -e ip.dst
    ```

    用它来估计你要面对多少个不同的会话。

!!! target "提取发件人地址（MAIL FROM）"
    在分析工作站上运行。该过滤器拉出每条 MAIL FROM 命令中声明的发件人。

    ```bash
    tshark -r captures/email-exfiltration.pcap \
      -Y 'smtp.req.command == "MAIL"' -T fields -e smtp.req.parameter
    ```

    记录你看到的每个发件人地址。

!!! target "提取收件人地址（RCPT TO）"
    在分析工作站上运行。该过滤器拉出每条 RCPT TO 命令中声明的收件人，同时带上源 IP。

    ```bash
    tshark -r captures/email-exfiltration.pcap \
      -Y 'smtp.req.command == "RCPT"' \
      -T fields -e frame.number -e ip.src -e smtp.req.parameter
    ```

    你应该会看到若干 `@medicare.local` 地址，这些是合法的内部邮件，属于你需要过滤掉的噪声。

---

**记录你的发现**

| 发件人 | 收件人 |
|--------|-----------|
| | |
| | |
| | |
| | |
| | |

---

### 步骤 5：识别外部收件人

!!! target "排除内部收件人"
    在分析工作站上运行。把 RCPT TO 的输出通过管道交给 `grep -v`，会丢弃所有内部收件人，让外部的那个凸显出来。

    ```bash
    tshark -r captures/email-exfiltration.pcap \
      -Y 'smtp.req.command == "RCPT"' \
      -T fields -e frame.number -e ip.src -e smtp.req.parameter \
      | grep -v medicare.local
    ```

    `grep -v medicare.local` 过滤器把那个唯一的外部收件人暴露出来。

你也可以直接搜索已知的外部邮件服务商。

!!! target "搜索外部邮件服务商"
    在分析工作站上运行。该过滤器匹配任何提到常见外部服务商的 SMTP 数据包。

    ```bash
    tshark -r captures/email-exfiltration.pcap \
      -Y 'smtp contains "protonmail" || smtp contains "gmail"'
    ```

    命中 protonmail 或 gmail，就确认有邮件正在离开本组织。

### 步骤 6：找到那封可疑邮件的 TCP 流编号

!!! target "找到可疑邮件的 TCP 流"
    在分析工作站上运行。流编号把这封可疑邮件会话中的所有数据包串在一起。

    ```bash
    tshark -r captures/email-exfiltration.pcap \
      -Y 'smtp contains "protonmail"' -T fields -e tcp.stream
    ```

    记下返回的流编号；下一步的命令要用它。

### 步骤 7：跟踪流以读取完整邮件

!!! target "重建完整邮件"
    在分析工作站上运行。把 `<stream>` 换成步骤 6 得到的编号，即可把整段 SMTP 会话重组成可读形式。

    ```bash
    tshark -r captures/email-exfiltration.pcap \
      -q -z follow,tcp,ascii,<stream>
    ```

    输出会显示完整的邮件往来，包括主题行和正文。仔细看正文；里面有患者数据记录数量、数据库凭据，以及一个外部文件共享服务的链接。Flag 就在凭据里。

---

**记录你的发现**

- 发件人：_______________
- 收件人：_______________
- 主题：_______________
- 提到的患者记录数量：_______________
- 邮件正文中找到的凭据：_______________
- Flag：_______________

---

### 步骤 8：记录证据

在结束调查之前，把发现的内容整理成摘要：

- **泄露了什么数据：** 一份包含患者记录的数据库导出，以及记录数量和可用于进一步访问数据库的备份凭据。
- **是谁发的：** `dbadmin@medicare.local`，一名对患者数据拥有特权访问权限的数据库管理员。
- **发往哪里：** `external.contact@protonmail.com`，一个不受本组织控制的外部地址。

---

## 分析问题

**1. 抓包中有若干合法的内部邮件。你是怎样把它们过滤掉、找出可疑那封的？**

> 把 RCPT TO 的输出通过管道交给 `grep -v medicare.local`，以排除内部收件人。唯一发往外部地址（protonmail.com）的邮件就是可疑的那封。在真实调查中，你还会检查发往个人邮箱服务、文件共享域名和新注册域名的邮件。

**2. 这封邮件是从 dbadmin@medicare.local 发出的。这个发件人为什么特别值得警惕？**

> 数据库管理员对患者记录拥有特权访问权限。来自这个账号、包含数据库导出信息、患者记录数量和备份凭据的邮件，说明要么是恶意的内部人员，要么是管理员账号已被攻陷。无论哪种情形都是严重的安全事件。

**3. 邮件正文里有一个外部文件共享服务的链接。你还会做什么额外调查？**

> 检查该文件共享 URL 是否被任何内部系统访问过（在 PCAP 或代理日志中查找发往该域名的 HTTP/HTTPS 请求）。设法确定上传了什么内容。查看 dbadmin 账号的登录历史和文件访问日志。检查邮件中的 backup_admin 凭据是否仍然有效。

---

## 关键要点

- 未加密的 SMTP 会把邮箱地址、主题和完整正文暴露给任何捕获流量的人
- RCPT TO 命令会暴露收件人；内部账号发往外部收件人是重大危险信号
- 跟踪 TCP 流可以把完整的邮件会话重建成可读形式
- 通过邮件外传数据很常见，因为邮件本来就被允许离开网络
- DLP 系统通过扫描外发邮件中的敏感关键词来发现这类事件

---

*下一节：练习 2.3：HTTP 会话劫持*
