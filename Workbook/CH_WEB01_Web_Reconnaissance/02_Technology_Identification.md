# 练习 W1.2：指纹识别

## 开始之前

- 确认你的 VPN 连接已建立，并且能访问实验网络。
- 你应当已完成练习 W1.1，并熟悉在命令行中使用 curl。
- 不需要任何凭据：所有信息都从公开响应中收集。

## 场景

在对 TechStart Inc 的评估继续推进，**Sarah Chen** 想弄清公司的 Web 应用由哪些技术驱动。你在上一个练习中的目录枚举揭示了若干路径，但 Sarah 需要知道完整的技术栈（Web 服务器软件、编程语言、框架和内容管理系统），以便她的团队评估是否有组件存在已知漏洞。

应用可通过 `target.lab` 访问。你的任务是识别所有在用的技术，并尽可能记录版本号。

## 你的目标

- 使用 curl 检查 HTTP 响应头中的服务器与框架信息
- 运行 whatweb 进行全面的技术指纹识别
- 识别在用的 Web 服务器、编程语言、框架与 CMS
- 探查可确认平台的 CMS 专属目录与文件
- 记录发现的所有版本号
- 记录你的发现并提交 Flag

---

## 背景：为什么指纹识别很重要

Web 应用技术栈中的每一款软件都会引入各自的一组潜在漏洞。Apache Web 服务器有不同于 Nginx 的弱点。PHP 应用面临的威胁与基于 Node.js 构建的应用不同。WordPress 站点的攻击面与定制开发的应用完全不同。知道确切的技术栈，就能把「一个泛泛的 Web 应用」转化为一组具体的软件目标，每个目标都有自己的 CVE 历史。

```mermaid
graph TD
    A["Web 应用"]
    A --> B["Web 服务器\nApache、Nginx、IIS"]
    A --> C["语言\nPHP、Python、Node.js"]
    A --> D["CMS 平台\nWordPress、Drupal、Joomla"]
    A --> E["CMS 目录\n/wp-admin、/wp-content、\n/wp-includes"]
    B --> F["与版本相关的 CVE"]
    C --> F
    D --> F
    E --> G["管理面板、\n主题文件、\n插件漏洞"]
```

指纹识别（也称 fingerprinting）会从多个渠道收集这些信息：

| 来源                 | 揭示了什么                                | 示例                           |
|----------------------|--------------------------------------------|---------------------------------|
| `Server` 响应头      | Web 服务器软件及版本                       | `Apache/2.4.54`               |
| `X-Powered-By`       | 后端语言或框架                             | `PHP/8.1.0`                   |
| 自定义响应头         | CMS 或框架标识                             | `X-Framework: WordPress/6.2.0`|
| HTML 源码            | Meta 标签、脚本引用                        | `<meta name="generator" content="WordPress 6.2">`|
| 已知文件路径         | 确认 CMS 结构                              | `/wp-admin/`、`/readme.html`  |
| `robots.txt`         | 目录结构、CMS 目录                         | `Disallow: /wp-admin/`        |

当你识别出 WordPress 这样的 CMS 时，攻击面会急剧扩大。WordPress 有自己的管理面板（`/wp-admin`）、存在已知漏洞的插件生态、可能泄露信息的主题文件，以及像 `readme.html` 这样会披露确切版本的配置文件。

## 工具入门：curl 与 whatweb

**curl** 是一款通过 URL 传输数据的命令行工具。在侦察中，它最有用的功能是抓取 HTTP 响应头。

```bash
curl -I <url>          # Fetch headers only (HEAD request)
curl -v <url>          # Verbose output showing full request and response
curl -s <url>          # Silent mode (suppress progress bar)
```

**用于侦察的关键 curl 选项：**

| 选项         | 用途                                         |
|--------------|----------------------------------------------|
| `-I`         | 发送 HEAD 请求，仅显示响应头                 |
| `-v`         | 显示完整的 HTTP 交互（详细模式）             |
| `-s`         | 抑制进度条                                   |
| `-L`         | 跟随重定向                                   |
| `-A <agent>` | 设置自定义 User-Agent 字符串                 |

**whatweb** 是一款 Web 应用指纹识别工具，它通过把响应特征与已知指纹库进行匹配来识别技术。

```bash
whatweb <url>           # Basic fingerprinting
whatweb -v <url>        # Verbose output with details
whatweb -a 3 <url>      # Aggressive mode (more requests, more detail)
```

whatweb 会检查 HTTP 响应头、HTML 内容、JavaScript 文件、Cookie 和 URL 模式，从而构建一份全面的技术画像。

---

## 操作步骤

### 步骤 1：启动练习

进入 **Learning Paths**，再进入 **Web**，再进入 **Level 1**，点击 **Launch**，等待状态变为 **Running**，记下**目标主机名**（`target.lab`）。

### 步骤 2：用 curl 抓取响应头

先从检查 HTTP 响应头开始。

!!! kali "用 curl 抓取响应头"
    ```bash
    curl -I http://target.lab
    ```

输出会显示服务器返回的响应头。请特别注意三个响应头：

- **`Server`**：标识 Web 服务器软件与版本（如 `Apache/2.4.54`）
- **`X-Powered-By`**：透露后端编程语言（如 `PHP/8.1.0`）
- **`X-Framework`**：自定义响应头，可能标识 CMS 或框架

记录每个响应头的值。在本练习中，服务器有意配置为 `ServerTokens Full`，也就是披露最大限度的版本信息。在生产环境中，管理员应当抑制这些细节。

### 步骤 3：运行 whatweb

使用 whatweb 做全面的指纹识别。

!!! kali "用 whatweb 对技术栈做指纹识别"
    ```bash
    whatweb http://target.lab
    ```

whatweb 会生成一份简洁的技术识别摘要。若需要更多细节，可改用详细模式。

!!! kali "以详细模式运行 whatweb"
    ```bash
    whatweb -v http://target.lab
    ```

详细输出会逐项拆解识别到的每种技术，并给出匹配到的证据。留意 CMS 的识别结果：whatweb 可能通过识别其特有的文件结构、Meta 标签或响应模式来判断出内容管理系统。

### 步骤 4：检查 HTML 源码

抓取完整页面，在 HTML 中寻找技术线索。

!!! kali "用 curl 获取 HTML 源码"
    ```bash
    curl -s http://target.lab
    ```

留意以下内容：

- **Meta generator 标签**：`<meta name="generator">` 标签常常标识出 CMS 及其版本
- **脚本标签**：`<script src="/wp-includes/js/...">` 路径会暴露 WordPress
- **CSS 引用**：`/wp-content/themes/` 路径可确认 WordPress 主题体系
- **HTML 注释**：开发者有时会留下与框架相关的注释

如果页面引用了 `/wp-content/`、`/wp-includes/` 或 `/wp-admin/` 之类的路径，说明应用运行在 WordPress 上，或是在模拟其结构。

### 步骤 5：探查 CMS 专属路径

一旦识别出 CMS，就检查它已知的文件路径。WordPress 有几个可预测的位置。

!!! kali "探测 WordPress 的文件路径"
    ```bash
    curl http://target.lab/readme.html
    curl http://target.lab/robots.txt
    curl http://target.lab/wp-admin/
    curl http://target.lab/wp-content/
    curl http://target.lab/wp-includes/
    ```

- **`readme.html`**：WordPress 自带一个 readme 文件，其中常常包含版本号
- **`robots.txt`**：可能列出站点所有者希望从搜索引擎中隐藏的 WordPress 专属目录
- **`/wp-admin/`**：WordPress 的管理面板；检查它是否可访问、其中有什么

逐一检查这些路径。本练习的 Flag 就在其中一个 CMS 专属目录里。

### 步骤 6：检查管理目录

进入 WordPress 管理目录，寻找暴露的文件。

!!! kali "在管理目录中查找 Flag 文件"
    ```bash
    curl http://target.lab/wp-admin/
    curl http://target.lab/wp-admin/flag.txt
    ```

WordPress 的管理目录中有时会含有配置文件、备份脚本，或者是本例中一个本不应公开访问的 Flag 文件。你无需身份验证就能访问到它，这正是漏洞所在。

### 记录你的发现

> **目标主机名：** _______________
>
> **技术栈：**
>
> | 组件             | 识别到的值                | 来源（响应头/页面/路径）  |
> |------------------|---------------------------|---------------------------|
> | Web 服务器       |                           |                           |
> | 语言             |                           |                           |
> | CMS / 框架       |                           |                           |
> | CMS 版本         |                           |                           |
>
> **发现的 CMS 目录：**
>
> | 路径              | 是否可访问？ | 内容                       |
> |-------------------|-------------|----------------------------|
> | `/wp-admin/`      |             |                            |
> | `/wp-content/`    |             |                            |
> | `/wp-includes/`   |             |                            |
> | `/readme.html`    |             |                            |
>
> **提交方式：** 在练习页面按你恢复出的原样输入 Flag，保留 `OCR{...}` 外壳。
>
> **Flag：** `OCR{_______________}`

### 步骤 7：记录 Flag

在练习页面上以 `OCR{________}` 的格式输入指纹识别过程中发现的 Flag。

---

## 分析问题

**1. 为什么 Web 服务器默认会在 `Server` 响应头中包含版本信息？**

> HTTP 规范把 `Server` 响应头定义为服务器表明自身身份的方式。大多数 Web 服务器软件默认包含版本，用于互操作与调试。从安全角度看，这属于信息泄露：管理员应当配置服务器，在生产环境中抑制或最小化版本细节（例如 Apache 中的 `ServerTokens Prod`）。

**2. 为什么识别出 WordPress 这样的 CMS 比只识别 Web 服务器更有价值？**

> 识别出 CMS 会打开一个大得多的攻击面。WordPress 有已知的管理面板路径（`/wp-admin`）、漏洞频出的插件生态、可能泄露信息的主题文件，以及可预测的文件结构。知道 CMS 版本就能对应到具体的 CVE 与已知利用方式。仅凭 Web 服务器，你对应用漏洞的了解要少得多。

**3. 为什么应当从生产环境的 WordPress 安装中删除 `readme.html` 之类的默认文件？**

> 像 `readme.html` 这样的默认文件会披露确切的 WordPress 版本，而版本直接对应已知漏洞。读到该 readme 文件的攻击者可以立即搜索针对该特定版本的利用方式。删除默认文件是 WordPress 加固的一部分：它并不能修复漏洞，但能移除帮助攻击者定位漏洞的信息。

---

## 关键要点

- **HTTP 响应头**是最快的技术信息来源：先检查 `Server`、`X-Powered-By` 和自定义响应头
- **whatweb**通过把响应特征与已知技术指纹匹配，实现自动化指纹识别
- **CMS 识别**（例如 WordPress）会揭示一整套已知路径、管理面板与漏洞
- **默认文件**如 `readme.html` 与 `robots.txt` 常常泄露版本号与目录结构
- **CMS 专属目录**（`/wp-admin/`、`/wp-content/`）本应有访问控制，却经常被暴露在外
- **版本号**是关键细节：它直接对应漏洞库与已知利用方式
