# 练习 1.2：HTTP 流量分析

## 开始之前

在练习 1.1 中，你用 grep、awk 和 Unix 计数管道分析了纯文本防火墙日志。本练习转向另一种证据格式：数据包捕获（PCAP）文件。你不再阅读人类可读的日志行，而是处理记录下来的网络流量，并用 tshark 对其进行解码。

tshark 是 Wireshark 的命令行版本。继续之前请确认它已安装。

!!! kali "确认已安装 tshark"
    在你的分析员 Kali 工作站上运行版本检查，确认在下载捕获文件之前该工具已就绪。

    ```bash
    tshark --version
    ```

    如果命令返回版本信息，你就可以继续了。如果找不到该命令，请先通过发行版的包管理器安装 `tshark` 软件包，再开始实验。

## 场景

MediCare 区域医院的网络监控系统在一个本应只使用 HTTPS 的网段上发现了明文 HTTP 流量。告警指向一个医疗记录门户，它似乎在未加密的情况下传输登录凭据。该可疑会话的数据包捕获已保存下来供分析。

作为负责调查的分析员，你需要下载捕获文件、识别未加密的流量、提取所有被暴露的凭据，并判断风险范围。

## 你的目标

- 从目标机器下载数据包捕获文件。
- 使用 tshark 在捕获文件中识别 HTTP 流量。
- 定位以明文传输的登录凭据。
- 理解为什么 HTTP 用于认证是危险的。
- 找到并提交 Flag。

## 背景：HTTP 与 HTTPS

HTTP 以明文传输每一个字节。当用户通过 HTTP 提交登录表单时，其用户名和密码会以可读文本的形式在网络中传输。任何有能力捕获该流量的人——同一 WiFi 网络上的攻击者、被攻陷的路由器，或物理网络分路器——都能直接读到凭据。

HTTPS 把 HTTP 包裹在 TLS 加密层中。即使攻击者捕获了 HTTPS 流量，载荷也是加密的，在没有服务器私钥的情况下无法读取。TLS 握手是可见的，但实际内容（登录表单、医疗记录、会话令牌）受到保护。

在医疗环境中，这一区别具有合规层面的分量。HIPAA 要求在传输过程中对受保护健康信息（PHI）进行加密。一个运行在 HTTP 上的医疗记录门户不仅是一个安全漏洞，还是一种合规违规。你即将分析的捕获文件正好展示了在缺少加密时攻击者能看到什么。

## 工具入门：tshark

练习 1.2 是你第一个使用 tshark 的练习，所以在开始操作步骤之前，请花点时间了解这个工具。tshark 是 Wireshark 数据包分析引擎的命令行接口。它读取相同的 PCAP 文件，并支持与 Wireshark 图形界面相同的显示过滤语法，但它完全在终端中运行。

**读取捕获文件。** `-r` 标志指定输入文件。

```bash
tshark -r capture.pcap
```

**应用显示过滤器。** `-Y` 标志使用 Wireshark 显示过滤语法过滤数据包。

```bash
tshark -r capture.pcap -Y "http"
```

**提取特定字段。** `-T fields` 选项切换到字段提取模式，每个 `-e` 标志指定要输出的一个字段。字段使用点号表示法。

```bash
tshark -r capture.pcap -T fields -e http.request.method -e http.request.uri
```

**详细数据包解码。** `-V` 标志打印每个匹配数据包的所有协议层。

```bash
tshark -r capture.pcap -Y "http" -V
```

**协议分层统计。** `-q -z io,phs` 组合可以显示捕获文件中所有协议的分布，而不逐包打印。

```bash
tshark -r capture.pcap -q -z io,phs
```

**跟踪 TCP 流。** `-q -z follow,tcp,ascii,<stream>` 选项以可读形式重建完整的 TCP 会话。流编号标识要跟踪哪个会话。

```bash
tshark -r capture.pcap -q -z follow,tcp,ascii,0
```

**本练习中常用的显示过滤字段：**

| 过滤器 | 匹配内容 |
|--------|---------|
| `http` | 所有 HTTP 流量 |
| `http.request.method == "POST"` | 仅 HTTP POST 请求 |
| `http.file_data` | HTTP 消息体内容 |
| `tcp.stream` | TCP 流索引号 |
| `tls` | 所有 TLS/HTTPS 流量 |
| `frame contains "password"` | 任何包含字符串 "password" 的数据包 |

## 操作步骤

### 第 1 步：启动练习

在 Open Cyber Range 界面中，依次进入 **Network -> Level 1 -> HTTP Traffic Analysis** 并启动实验。等待状态指示器显示 **Running**，然后记下实验页面上显示的目标 IP。下文命令中凡是出现 `<target_ip>` 的地方，你都要替换成这个值。

### 第 2 步：下载数据包捕获文件

!!! kali "从目标下载数据包捕获文件"
    把 PCAP 文件从目标机器拉到你的本地工作目录。`curl` 下载在你的 Kali 工作站上运行，以便你离线分析捕获文件。

    ```bash
    curl http://<target_ip>/capture.pcap -o capture.pcap
    ```

    你应该会看到进度条，随后是文件已保存的确认信息。如果下载失败，请检查你的 VPN 连接，并确认目标 IP 正确。

### 第 3 步：获取协议概览

!!! kali "打印协议分层"
    在深入具体数据包之前，先对捕获文件中存在哪些协议有一个总体认识。

    ```bash
    tshark -r capture.pcap -q -z io,phs
    ```

    `-z io,phs` 选项打印协议分层，显示每个协议层的百分比和字节数。在输出中查找 HTTP 与 TLS 条目。两者同时出现，说明捕获文件中既有加密的 Web 流量，也有未加密的 Web 流量。

### 第 4 步：过滤 HTTP 流量

!!! kali "在捕获文件中过滤 HTTP 数据包"
    把视图缩小到仅 HTTP 数据包。

    ```bash
    tshark -r capture.pcap -Y "http"
    ```

    输出会列出每个 HTTP 数据包及其时间戳、源地址和目标地址，以及 HTTP 层摘要。你应该会看到 GET 和 POST 请求及其对应响应。注意目标主机；这就是医疗记录门户。

### 第 5 步：查找 POST 请求

!!! kali "过滤 HTTP POST 请求"
    登录表单通常通过 HTTP POST 提交凭据。专门过滤 POST 请求。

    ```bash
    tshark -r capture.pcap -Y 'http.request.method == "POST"'
    ```

    输出应显示一个或多个 POST 请求。这些是最可能包含凭据的数据包，因为 POST 是表单提交的标准方法。

---

**记录你的发现**

根据第 3 步到第 5 步的输出，记录以下内容：

- 捕获文件中出现的协议：_______________
- HTTP 数据包数量：_______________
- POST 请求数量：_______________
- POST 请求的目标主机：_______________

---

### 第 6 步：提取凭据

!!! kali "提取 POST 请求字段"
    现在提取能揭示提交内容的字段。使用 `-T fields` 选项配合多个 `-e` 标志，取出请求方法、URI、主机、内容类型和正文数据。

    ```bash
    tshark -r capture.pcap -Y 'http.request.method == "POST"' -T fields -e http.request.method -e http.request.uri -e http.host -e http.content_type -e http.file_data
    ```

    输出以制表符分隔的列显示提取出的字段。在 `http.file_data` 字段中，你应该会看到用户提交的表单数据，其中包括明文的用户名和密码。

!!! kali "对 POST 数据包进行详细解码"
    如果你想查看完整的数据包解码以获得更多上下文，请使用详细模式。

    ```bash
    tshark -r capture.pcap -Y 'http.request.method == "POST"' -V
    ```

    `-V` 详细模式会打印 POST 数据包的每一个协议层，从以太网一直到 HTTP。浏览输出，找到包含所提交凭据的 HTTP 表单数据部分。

### 第 7 步：跟踪 TCP 流

要查看完整的 HTTP 会话——请求与服务端响应一起——请跟踪包含该 POST 请求的 TCP 流。

!!! kali "找到 TCP 流编号"
    首先，找到该 POST 请求的流编号。

    ```bash
    tshark -r capture.pcap -Y 'http.request.method == "POST"' -T fields -e tcp.stream
    ```

!!! kali "重建完整的 TCP 会话"
    然后用该流编号（例如 `0`）跟踪完整会话。

    ```bash
    tshark -r capture.pcap -q -z follow,tcp,ascii,0
    ```

    `follow,tcp,ascii` 选项以 ASCII 形式重建整个 TCP 会话。你会看到客户端的 HTTP 请求（包括头部和 POST 正文），随后是服务端的 HTTP 响应。凭据在请求正文中清晰可见：

```
username=dr.johnson&password=OCR{<flag_here>}
```

Flag 的格式为 `OCR{<flag_here>}`。

---

**记录你的发现**

- POST 数据中发现的用户名：_______________
- POST 数据中发现的密码：_______________
- Flag：_______________
- POST 被提交到哪个 URI：_______________
- 服务端响应在 TCP 流中是否可见：_______________

---

## 分析问题

请思考以下问题，以加深你对该练习中所用技术的理解。

**1. 捕获文件中还包含 TLS 流量。当你尝试用 tshark 读取该流量时会发生什么？**

??? note "查看答案"

    TLS 流量表现为加密的应用数据。你能看到 TLS 握手消息（Client Hello、Server Hello、Certificate），但实际内容无法读取。运行 `tshark -r capture.pcap -Y "tls"` 只会显示加密记录，没有任何办法提取用户名、密码或页面内容。加密正是 HTTP 所缺少的那层保护。

**2. 一位医院管理员辩称，门户位于「内部网络」，所以 HTTP 是安全的。为什么这是错的？**

??? note "查看答案"

    内部网络并不能免于被窃听。内部威胁、被攻陷的工作站以及攻击者的横向移动，都发生在网络边界之内。任何获得同一网段上某台设备访问权的攻击者，都能用 tcpdump 或 Wireshark 之类的工具捕获流量。无论网络是内部还是外部，HIPAA 都要求对受保护健康信息加密。「内部即安全」的说法是一种误解，现实中许多数据泄露事件都与它有关。

**3. 你会用哪个 tshark 显示过滤器查找所有包含 "password" 一词的数据包？**

??? note "查看答案"

    `tshark -r capture.pcap -Y 'frame contains "password"'`：`frame contains` 过滤器会在每个数据包的原始字节中搜索指定字符串。该过滤器作用于所有协议层，能捕获 HTTP 表单数据、URL 参数或数据包载荷其他任何位置的密码。

## 要点回顾

- HTTP 以明文传输一切；凭据、会话令牌和数据对任何在网络路径上捕获流量的人都是可见的。
- tshark 使用与 Wireshark 相同的显示过滤语法，因此技能可以在命令行与图形界面之间迁移。
- `-T fields -e` 选项用于提取特定协议字段，输出干净且可脚本化处理。
- 用 `-q -z follow,tcp,ascii,<stream>` 跟踪 TCP 流，可以可读形式展示完整的客户端与服务端会话。
- HTTPS/TLS 使捕获到的流量无法读取，这就是任何处理认证或敏感数据的系统都必须加密的原因。
- 在医疗等受监管环境中，通过 HTTP 传输凭据既是安全漏洞，也是合规违规。