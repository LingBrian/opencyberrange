# 练习 W1.4：响应头分析

## 开始之前

- 确认你的 VPN 连接已建立，并且能访问实验网络。
- 你应当已完成练习 W1.1 至 W1.3，并熟悉 curl 的详细输出。
- 不需要任何凭据：响应头分析是纯粹的被动分析。

## 场景

TechStart Inc 的 **Sarah Chen** 提到，她的安全团队最近在公司位于 `secure.lab` 的 Web 应用上部署了多种安全响应头。她希望你验证这些配置，并找出任何信息泄露问题。即使应用代码本身是安全的，安全响应头配置错误或缺失也会让应用面临跨站脚本、点击劫持与协议降级攻击的风险。

你的任务是分析服务器返回的每一个 HTTP 响应头，评估整体安全态势，并找出通过响应头泄露的任何敏感信息，包括主页面之外的页面。

## 你的目标

- 抓取并检查目标返回的所有 HTTP 响应头
- 识别已存在的安全响应头并验证其配置
- 发现缺失的安全响应头，这类缺失会让应用处于风险之中
- 在 `Server`、调试类与自定义响应头中找出信息泄露
- 走出主页面，检查其他端点是否返回额外响应头
- 记录你的发现并提交 Flag

---

## 背景：HTTP 安全响应头

HTTP 响应头随浏览器与服务器之间的每个请求和响应一起传输。安全响应头指示浏览器启用特定防护：阻止跨站脚本、防止点击劫持，或强制使用加密连接。当这些响应头缺失时，浏览器会采用默认行为，而默认行为往往是宽松的。

```mermaid
graph TD
    A["HTTP 响应头"]
    A --> B["安全响应头\n（保护用户）"]
    A --> C["信息类响应头\n（标识服务器）"]
    A --> D["调试响应头\n（内部细节）"]
    B --> E["CSP、HSTS、\nX-Frame-Options"]
    C --> F["Server、X-Powered-By、\nX-Application-Version"]
    D --> G["X-Debug-Mode、\nX-Backend-Server、\nX-Secret-Key"]
```

**关键安全响应头：**

| 响应头 | 作用 | 建议取值 |
|--------------------------------|--------------------------------------------|----------------------------------|
| `Content-Security-Policy`     | 控制浏览器可以加载哪些资源                | `default-src 'self'`            |
| `Strict-Transport-Security`   | 强制后续所有请求使用 HTTPS                | `max-age=31536000`              |
| `X-Frame-Options`             | 防止页面被嵌入框架                        | `DENY` 或 `SAMEORIGIN`          |
| `X-Content-Type-Options`      | 阻止 MIME 类型嗅探                        | `nosniff`                       |
| `X-XSS-Protection`            | 启用旧版浏览器的 XSS 过滤器               | `1; mode=block`                 |
| `Referrer-Policy`             | 控制请求中携带的 Referer 信息             | `strict-origin-when-cross-origin` |

**应当留意的信息泄露响应头：**

| 响应头 | 风险 |
|--------------------------|---------------------------------------------------|
| `Server`                | 泄露 Web 服务器软件与版本                        |
| `X-Powered-By`          | 泄露后端语言或框架                               |
| `X-Backend-Server`      | 泄露内部服务器主机名                             |
| `X-Debug-Mode`          | 确认生产环境启用了调试模式                       |
| `X-Application-Version` | 泄露应用的确切版本，便于查询 CVE                 |
| 自定义响应头            | 可能包含密钥、内部路径或令牌                     |

缺失的安全响应头是一项发现，啰嗦的信息类响应头也是一项发现，泄露密钥的自定义响应头则是严重发现。它们全都要写进报告。

## 工具入门：用 curl 分析响应头

在响应头分析中，curl 提供两种基本模式：

```bash
curl -I http://target      # HEAD request: response headers only
curl -v http://target      # Verbose: full request and response with headers
```

**从详细输出中过滤响应头：**

```bash
curl -v http://target 2>&1 | grep "^<"    # Show only response headers
curl -v http://target 2>&1 | grep "^>"    # Show only request headers
```

`2>&1` 把标准错误重定向到标准输出，因为 curl 默认把详细输出写到标准错误。

**检查特定响应头：**

```bash
curl -I http://target | grep -i "x-frame-options"
curl -I http://target | grep -i "content-security-policy"
curl -I http://target | grep -i "strict-transport"
```

---

## 操作步骤

### 步骤 1：启动练习

进入 **Learning Paths**，再进入 **Web**，再进入 **Level 1**，点击 **Launch**，等待状态变为 **Running**，记下**目标主机名**（`secure.lab`）。

在浏览器中打开 `http://secure.lab`。主页面说明该应用需要通过响应头分析来找到 Flag。Flag 并不在页面内容中：它藏在 HTTP 响应头本身里。

### 步骤 2：抓取全部响应头

先用 HEAD 请求查看主页面返回的所有响应头。

!!! kali "抓取全部响应头"
    ```bash
    curl -I http://secure.lab
    ```

逐行阅读响应中的每个响应头。你应当看到标准响应头与自定义响应头混在一起。把它们逐个记下来：这台服务器是故意配置成过度泄露信息的。

重点找这些响应头：

- **`Server`**：会显示确切的 Apache 版本与操作系统
- **`X-Powered-By`**：泄露 PHP 版本
- **`X-Backend-Server`**：泄露内部主机名（例如 `web-server-01.internal.lab`）
- **`X-Debug-Mode`**：确认调试已启用（生产环境中绝不应开启）
- **`X-Application-Version`**：泄露应用版本号
- **`X-XSS-Protection: 0`**：被故意设为关闭（最弱的可能取值）

### 步骤 3：检查缺失的安全响应头

逐个系统地检查每个关键安全响应头。

!!! kali "检查缺失的安全响应头"
    ```bash
    curl -I http://secure.lab | grep -i "strict-transport"
    curl -I http://secure.lab | grep -i "content-security-policy"
    curl -I http://secure.lab | grep -i "x-frame-options"
    curl -I http://secure.lab | grep -i "x-content-type-options"
    ```

服务器故意缺失了几个关键安全响应头：

- **没有 `Strict-Transport-Security`**：容易受到 SSL 剥离攻击
- **没有 `X-Frame-Options`**：容易受到点击劫持
- **没有 `X-Content-Type-Options`**：容易受到 MIME 类型嗅探
- **没有 `Content-Security-Policy`**：容易受到通过资源注入实施的 XSS

每一个缺失的响应头都是你报告中的一项发现。

### 步骤 4：探索其他端点

主页面并不是唯一的端点。服务器在不同页面上往往会返回不同的响应头。检查是否存在 `headers.php` 端点。

!!! kali "探测 headers.php 端点"
    ```bash
    curl -v http://secure.lab/headers.php
    ```

仔细阅读响应头。该端点包含主页面没有的额外自定义响应头：

- **`X-Flag-Hint`**：一个指向 Flag 的提示响应头
- **`X-Internal-Server`**：确认内部主机名
- **`X-Secret-Key`**：包含 Flag 值本身

本练习的 Flag 直接嵌在 `/headers.php` 端点的某个 HTTP 响应头中。这种放置方式展示了真实世界的风险：开发者有时会把密钥、API Key 或调试信息塞进自定义 HTTP 响应头，以为用户不会去检查原始 HTTP 流量。

### 步骤 5：从响应头中取出 Flag

要干净地取出承载 Flag 的响应头，只过滤这个密钥响应头即可。

!!! kali "从响应头中取出 Flag"
    ```bash
    curl -I http://secure.lab/headers.php | grep -i "x-secret-key"
    ```

`X-Secret-Key` 响应头的值就是 Flag。

### 步骤 6：建立安全响应头审计表

对照最佳实践逐项检查每个响应头，形成一份完整的审计结果：

| 响应头 | 期望值 | 是否存在？ | 取值 / 备注 |
|-----------------------------|-----------------|--------|---------------|
| `Content-Security-Policy`  | 存在           |       |              |
| `Strict-Transport-Security` | 存在           |       |              |
| `X-Frame-Options`          | `DENY`         |       |              |
| `X-Content-Type-Options`   | `nosniff`      |       |              |
| `X-XSS-Protection`         | `1; mode=block` |       |              |
| `Server`                   | 最少信息       |       |              |
| `X-Powered-By`             | 缺失           |       |              |
| `X-Backend-Server`         | 缺失           |       |              |
| `X-Debug-Mode`             | 缺失           |       |              |

### 记录你的发现

> **目标主机名：** _______________
>
> **信息泄露响应头（主页面）：**
>
> | 响应头 | 取值 |
> |--------------------------|-------------------------------------|
> | `Server`                |                                    |
> | `X-Powered-By`          |                                    |
> | `X-Backend-Server`      |                                    |
> | `X-Debug-Mode`          |                                    |
> | `X-Application-Version` |                                    |
> | `X-XSS-Protection`      |                                    |
>
> **缺失的安全响应头：**
>
> | 响应头 | 缺失时的风险 |
> |-----------------------------|-------------------------------------|
> |                            |                                    |
> |                            |                                    |
>
> **`/headers.php` 返回的额外响应头：**
>
> | 响应头 | 取值 |
> |---------------------|----------------------------------------|
> | `X-Flag-Hint`      |                                       |
> | `X-Internal-Server` |                                       |
> | `X-Secret-Key`     |                                       |
>
> **提交方式：** 在练习页面按你恢复出的原样输入 Flag，保留 `OCR{...}` 外壳。
>
> **Flag：** `OCR{_______________}`

### 步骤 7：记录 Flag

在练习提交页面上以 `OCR{________}` 的格式输入 `X-Secret-Key` 响应头中的 Flag。

---

## 分析问题

**1. 为什么缺失 Content-Security-Policy 响应头是一个安全问题？**

> 没有 CSP，浏览器会从任何源加载资源（脚本、样式、图片）。攻击者一旦找到跨站脚本漏洞，就可以注入一个指向自己服务器的 script 标签，浏览器会毫无限制地执行它。CSP 限制了浏览器信任哪些源，从而把 XSS 的影响控制在有限范围内。

**2. 为什么 `X-Debug-Mode` 和 `X-Backend-Server` 这类调试响应头绝不应出现在生产环境中？**

> 调试响应头会暴露内部架构细节。`X-Backend-Server` 泄露的内部主机名能帮助攻击者绘制网络拓扑。`X-Debug-Mode: enabled` 确认应用运行在详细错误模式下，这通常意味着错误响应中会显示堆栈跟踪、数据库查询与文件路径。这些泄露的细节会大幅降低攻击者的工作难度。

**3. 为什么本练习把 Flag 藏在 `/headers.php` 的响应头里，而不是放在主页面？**

> 这个隐藏的 Flag 说明不同端点会返回不同的响应头。安全测试必须检查所有可访问页面上的响应头，而不只是主索引页。开发者常常添加带有额外响应头的调试端点或测试页面，从而造成信息泄露。只检查主页面的测试人员会完全错过次级端点上的发现。

---

## 关键要点

- **安全响应头**指示浏览器启用 XSS 过滤、强制 HTTPS 等防护
- **缺失的安全响应头**就是漏洞：没有它们，浏览器会采用宽松的默认行为
- **信息泄露响应头**会暴露软件版本、内部主机名与调试状态
- **自定义响应头**可能包含密钥：本练习的 Flag 就嵌在 `X-Secret-Key` 里
- **不同端点返回不同响应头**：一定要检查主页面之外的路径
- **带 `-I` 与 `-v` 的 curl**是快速分析响应头的首选工具
- **`/headers.php`**是 Web 应用中响应头测试端点的常见命名