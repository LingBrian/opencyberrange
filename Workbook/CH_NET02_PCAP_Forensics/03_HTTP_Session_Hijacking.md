# 练习 2.3：HTTP 会话劫持

## 开始之前

练习 2.1 和 2.2 聚焦于从明文协议中窃取凭据；FTP 和 Telnet 以明文传输密码，拿到抓包的攻击者可以直接读出。本练习引入另一种攻击方式：**会话劫持**。攻击者不再窃取密码，而是窃取一个有效的会话令牌，用它冒充已经通过认证的用户。

本练习的所有分析都通过 SSH 连接用 `tshark` 完成。你 SSH 登录到 `<target_ip>` 上的分析工作站，这个地址就是启动页显示的那个。

## 场景

一名患者报告 MediCare 患者门户上有可疑活动；其医疗记录从一个陌生的位置被访问过。首席安全分析师 Marcus Thompson 怀疑是会话劫持：有人截获并重用了有效的会话 Cookie，冒充已经认证的用户。网络监控捕获了事件时间窗内的相关流量。你的任务是分析捕获的流量，确认攻击，识别攻击者，并确定哪些数据被访问了。

## 你的目标

- SSH 登录分析容器
- 识别服务器在什么时候签发了会话 Cookie
- 追踪 Cookie 在不同源 IP 之间的使用情况
- 发现会话劫持；同一个 Cookie 被不同 IP 使用
- 确定攻击者访问了什么
- 找到并提交 Flag

## 背景：HTTP 会话管理与会话劫持

Web 应用使用 **Cookie** 来跟踪已登录用户。典型流程是这样的：用户通过登录表单提交凭据，服务器验证凭据。如果认证成功，服务器会返回一个包含 **会话 ID** 的 `Set-Cookie` 响应头：这是一个标识该用户会话的唯一令牌。浏览器保存这个 Cookie，并在之后每个发往同一站点的请求中自动带上它。服务器在每次请求时检查该 Cookie，如果有效，就授予访问权限，而无需用户重新登录。

**会话劫持**发生在攻击者获取到有效的会话 Cookie，并从自己的机器上重放它的时候。攻击者不需要用户的密码。服务器收到 Cookie，验证通过，就像请求来自合法用户一样授予访问权限。攻击者获取 Cookie 有几种方式：

- **网络嗅探**：如果应用使用 HTTP 而不是 HTTPS，Cookie 以明文传输，任何监听网络的人都能捕获
- **跨站脚本（XSS）**：注入页面的恶意 JavaScript 可以读取 Cookie 并将其外传给攻击者
- **恶意软件**：受害者机器上的软件可以从浏览器的存储中提取 Cookie

首要的检测指标很直接：**同一个会话 Cookie 从两个不同的源 IP 出现**。合法用户通常不会在会话中途更换 IP 地址。

防御依赖多个层面。**HTTPS** 加密所有流量，包括 Cookie，因此网络嗅探拿不到可用的东西。**Secure** Cookie 标志告诉浏览器只在 HTTPS 连接上发送该 Cookie。**HttpOnly** 标志阻止 JavaScript 读取 Cookie，从而阻断基于 XSS 的窃取。服务器端的 **IP 绑定** 会在源 IP 与最初认证时的 IP 不一致时拒绝该 Cookie。

## 演练

### 步骤 1：启动练习

从启动器启动实验环境。等待容器初始化完成后再继续。

### 步骤 2：连接分析容器

!!! kali "连接到分析容器"
    在你的 Kali 终端里运行。把 `<target_ip>` 换成启动页显示的地址。SSH 会话会把你带到预置好的分析主机上。

    ```bash
    ssh analyst@<target_ip>
    ```

    出现提示时输入密码 `MediCare2024#`。

!!! target "确认抓包文件存在"
    SSH 会话连上之后，在分析容器上运行。该列表在开始之前确认 PCAP 已经就位。

    ```bash
    ls captures/
    ```

    你应该会看到 `session-hijack.pcap`。

### 步骤 3：查看协议概览

!!! target "获取协议层级概览"
    在分析容器上运行。`-z io,phs` 选项会按数据包数量显示协议层级，让你看清哪些协议承载了会话活动。

    ```bash
    tshark -r captures/session-hijack.pcap -q -z io,phs
    ```

    你应该会看到 80 端口上的 HTTP 流量，会话活动就发生在那里。注意这里没有 TLS；所有流量都未加密。

### 步骤 4：查找 Set-Cookie 响应头

!!! target "查找 Set-Cookie 响应头"
    在分析容器上运行。`http.set_cookie` 过滤器显示服务器每次签发会话 Cookie 的响应。

    ```bash
    tshark -r captures/session-hijack.pcap -Y "http.set_cookie" \
      -T fields -e frame.number -e ip.src -e ip.dst -e http.set_cookie
    ```

    记下哪些客户端 IP 收到了 Cookie，以及 Cookie 的值是什么。

---

**记录你的发现**

- 哪些 IP 地址收到了服务器发来的 `Set-Cookie` 响应头？
- 会话 Cookie 的名称和值是什么？
- Cookie 首次签发是在哪个帧？

---

### 步骤 5：追踪所有 Cookie 使用

!!! target "列出每个携带 Cookie 的请求"
    在分析容器上运行。`http.cookie` 过滤器显示客户端每次出示会话 Cookie 的 HTTP 请求。

    ```bash
    tshark -r captures/session-hijack.pcap -Y "http.cookie" \
      -T fields -e frame.number -e ip.src -e ip.dst -e http.request.uri -e http.cookie
    ```

    看源 IP；如果只有合法用户在浏览，你应该只看到一个 IP。如果出现了第二个 IP 在使用同一个 Cookie，那就是劫持的迹象。

!!! target "定位最初的登录请求"
    在分析容器上运行。该过滤器找到发往登录端点的 POST 请求，确认到底是哪个 IP 真正完成了认证。

    ```bash
    tshark -r captures/session-hijack.pcap \
      -Y "http.request.method == POST and http.request.uri contains login" \
      -T fields -e frame.number -e ip.src -e ip.dst -e http.request.uri
    ```

    这个 POST 的源 IP 就是完成登录的合法用户。

### 步骤 6：识别劫持行为

!!! target "找出共用同一个 Cookie 的 IP"
    在分析容器上运行。该过滤器锁定一个具体的会话 Cookie，并列出出示过它的不同源 IP。

    ```bash
    tshark -r captures/session-hijack.pcap \
      -Y 'http.cookie contains "SESSIONID=abc123def456"' \
      -T fields -e ip.src | sort -u
    ```

    如果出现两个不同的 IP，说明会话被劫持了。执行登录的那个 IP 是合法用户，另一个是攻击者。

---

**记录你的发现**

- 合法用户 IP：_______________
- 攻击者 IP：_______________
- 共用的会话 Cookie 值：_______________
- 合法会话与攻击者首个请求之间的时间间隔（约）：_______________

---

### 步骤 7：检查攻击者访问了什么

!!! target "检查攻击者的活动"
    在分析容器上运行。该过滤器把抓包范围限定在攻击者的 IP 上，让你读到其请求的每一个 URI。

    ```bash
    tshark -r captures/session-hijack.pcap \
      -Y "ip.src == 10.0.1.87 and http" \
      -T fields -e frame.number -e http.request.method -e http.request.uri -e http.cookie
    ```

    查看攻击者请求的 URI。你应该会看到发往 `/api/medical-records` 这类端点的请求：攻击者利用被劫持的会话访问敏感的患者数据。注意攻击者从未访问过 `/login`，也从未发送 POST 去做认证。他们直接用偷来的 Cookie 访问受保护的资源。

### 步骤 8：跟踪攻击者的 TCP 流

要查看完整的请求和响应内容，请跟踪攻击者的其中一条 TCP 流。首先，从攻击者的某个数据包中确定 TCP 流编号。

!!! target "跟踪攻击者的 TCP 流"
    在分析容器上运行。把 `<stream_number>` 换成你确定的流索引，即可重组完整的请求与响应内容。

    ```bash
    tshark -r captures/session-hijack.pcap -q -z follow,tcp,ascii,<stream_number>
    ```

    在流输出中，仔细检查 Cookie 的值：

```
SESSIONID=abc123def456OCR{<flag_here>}xyz789
```

Flag 就嵌在会话 Cookie 的值里，格式为 `OCR{<flag_here>}`。

## 分析问题

**1. 你是怎样判断哪个 IP 是合法用户、哪个是攻击者的？**

> 合法用户（10.0.1.15）发出了登录 POST 请求，并收到了服务器的 Set-Cookie 响应头。攻击者（10.0.1.87）从未登录；他们在约七分钟之后出现，使用同一个 Cookie，之前没有任何认证过程。攻击者 IP 缺少登录序列，这是关键指标。

**2. 这次攻击发生在 HTTP（80 端口）上。HTTPS 会怎样阻止它？**

> HTTPS 会加密包括 Cookie 在内的所有流量。嗅探网络的攻击者只能看到加密数据，无法提取会话 Cookie。再配合 Secure Cookie 标志（它阻止浏览器通过 HTTP 发送 Cookie），HTTPS 就能消除基于网络的会话劫持。

**3. 即使没有 HTTPS，哪些 Cookie 属性也能让会话劫持更难？**

> HttpOnly 阻止 JavaScript 读取 Cookie，从而阻断基于 XSS 的窃取。SameSite=Strict 阻止 Cookie 在跨站请求中被发送，从而阻断 CSRF。较短的会话超时能缩小攻击者重用被窃 Cookie 的机会窗口。服务器端的 IP 绑定会在源 IP 与最初认证的 IP 不一致时拒绝该 Cookie。这些都不能完全取代 HTTPS，但它们增加了纵深防御。

## 关键要点

- 会话劫持不窃取凭据也能获得访问权限；攻击者重放有效的会话 Cookie 来冒充已认证用户
- 最典型的迹象是同一个会话 Cookie 从两个不同的源 IP 出现
- tshark 可以在整个抓包范围内追踪 Cookie 的签发（`Set-Cookie` 响应头）和使用（`Cookie` 请求头）
- HTTP 以明文传输 Cookie，使基于网络的会话窃取变得轻而易举
- 带 Secure 和 HttpOnly Cookie 标志的 HTTPS 是防御会话劫持的主要手段
