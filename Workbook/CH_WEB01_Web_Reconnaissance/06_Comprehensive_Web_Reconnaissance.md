# 练习 W1.6：综合 Web 侦察

## 开始之前

- 确认你的 VPN 连接已建立，并且能访问实验网络。
- 你应当已完成练习 W1.1 至 W1.5，并熟悉全部侦察工具。
- 本练习综合了本章的每一种技术，如有需要请先复习你的笔记。

## 场景

你正在为 TechStart Inc 完成渗透测试的侦察阶段。**Sarah Chen** 要求你提交一份综合安全评估报告，把用过的全部技术整合起来：目录枚举、技术识别、HTTP 方法测试、响应头分析与子域名发现。

目标应用可通过 `target.lab` 访问。TechStart 需要在正式上线前依据这些信息确定安全改进的优先级。你的报告将构成本次项目下一阶段的基础。

本章的压轴练习把一切串在一起。你不会学到新工具，而是要把已经学到的全部内容应用到一个系统化的工作流程中，让每一步的发现都引出下一步。

## 你的目标

- 执行目录枚举，发现隐藏的路径与文件
- 通过响应头与指纹识别，摸清完整的技术栈
- 对发现的端点测试 HTTP 方法，查找配置错误
- 分析安全响应头，找出缺失的防护与信息泄露
- 沿着跨越多种技术的线索链定位 Flag
- 记录你的发现并提交 Flag

---

## 背景：侦察工作流程

专业渗透测试人员不会随意乱跑工具。他们会遵循一套结构化的流程，确保不漏掉任何东西。每项技术都建立在前一项之上，某一步的发现会为下一步提供方向。

```mermaid
graph TD
    A["步骤 1：目录枚举\n发现包括 /robots.txt 在内的路径"]
    B["步骤 2：技术识别\n对技术栈做指纹识别"]
    C["步骤 3：HTTP 方法测试\n测试 /api/ 端点"]
    D["步骤 4：响应头分析\n检查 /headers.php 的线索"]
    E["步骤 5：跟随线索\n响应头揭示 Flag 路径"]
    F["Flag：/private/flag.txt"]

    A --> B --> C --> D --> E --> F
    A -- "robots.txt 列出\n隐藏目录" --> E
    D -- "X-Internal-Path 响应头\n指向 /private/" --> F
```

在本练习中，Flag 无法靠单一技术找到。你必须把多个步骤的发现串联起来：

1. **目录枚举**发现一个 `robots.txt`，其中列出了包括 `/private/` 在内的隐藏目录
2. 对 `/headers.php` 做**响应头分析**，发现一个指向 Flag 文件的 `X-Internal-Path` 响应头
3. **两条线索都汇聚**到 Flag 所在位置 `/private/flag.txt`

这套流程映射了真实的渗透测试：高价值发现来自把不同技术中的观察联系起来。

---

## 操作步骤

### 步骤 1：启动练习

进入 **Learning Paths**，再进入 **Web**，再进入 **Level 1**，点击 **Launch**，等待状态变为 **Running**，记下**目标主机名**（`target.lab`）。

### 步骤 2：目录枚举

先从发现所有可访问的目录与文件开始。

!!! kali "枚举目标上的目录"
    ```bash
    gobuster dir -u http://target.lab -w /usr/share/wordlists/dirb/common.txt
    ```

你应当找到若干目录，包括 `/admin`、`/api`、`/backup`、`/config`、`/uploads` 与 `/private`。记录每个路径及其状态码。

要更彻底地扫描，可以加上文件扩展名。

!!! kali "扫描常见扩展名的文件"
    ```bash
    gobuster dir -u http://target.lab -w /usr/share/wordlists/dirb/common.txt -x txt,php,html,bak
    ```

这次扫描会揭示更多文件，尤其是 `robots.txt`、`version.txt` 与 `headers.php`。

### 步骤 3：检查 robots.txt

`robots.txt` 是检查任何 Web 服务器时首先要看的文件之一。它告诉搜索引擎爬虫应避开哪些路径；而对渗透测试人员来说，它是一张标出站点所有者希望隐藏的目录的地图。

!!! kali "取回 robots.txt 文件"
    ```bash
    curl http://target.lab/robots.txt
    ```

你应当看到针对若干目录的 `Disallow` 规则：

```
Disallow: /admin/
Disallow: /api/
Disallow: /backup/
Disallow: /config/
Disallow: /private/
Disallow: /uploads/
```

`/private/` 目录格外突出：随意浏览站点时它并不可见，却被明确列为爬虫禁止访问。这种明确列出使它成为高优先级的调查目标。

### 步骤 4：技术识别

对技术栈做指纹识别。

!!! kali "对服务器与应用栈做指纹识别"
    ```bash
    curl -I http://target.lab
    whatweb http://target.lab
    ```

响应头会揭示：

- **Server**：Apache 版本
- **X-Powered-By**：PHP 版本
- **X-Framework**：应用框架（例如 Laravel）
- **X-Application-Version**：应用的具体版本

检查 `version.txt` 获取更多版本细节。

!!! kali "读取版本文件"
    ```bash
    curl http://target.lab/version.txt
    ```

该文件明确列出了应用版本、框架版本与 PHP 版本：这些信息可以直接对应到 CVE 数据库。

### 步骤 5：HTTP 方法测试

测试目录枚举过程中发现的 API 端点。

!!! kali "探测 API 端点上的 HTTP 方法"
    ```bash
    curl -X OPTIONS http://target.lab/api/ -v
    curl -X PUT http://target.lab/api/ -v
    curl -X DELETE http://target.lab/api/ -v
    ```

`/api/` 端点返回 JSON 响应，并支持多种 HTTP 方法。记录哪些方法被允许、哪些返回错误。

### 步骤 6：响应头分析

检查 `/headers.php` 端点是否返回额外响应头。

!!! kali "查看 headers.php 返回的响应头"
    ```bash
    curl -v http://target.lab/headers.php
    ```

仔细阅读响应头。你应当发现：

- **`X-Security-Headers: Missing`**：确认安全响应头未配置
- **`X-Debug-Mode: enabled`**：生产环境中调试模式处于开启状态
- **`X-Internal-Path`**：泄露一个内部文件路径，指向 Flag 的位置
- **`X-Flag-Hint`**：一条提示，指引你检查某个特定目录

`X-Internal-Path` 响应头的值泄露了 Flag 文件在服务器上的完整路径。`X-Flag-Hint` 响应头则确认了应当检查哪个目录。

### 步骤 7：取回 Flag

`robots.txt`（步骤 3）与 `X-Internal-Path` 响应头（步骤 6）指向同一个位置。把 Flag 取下来。

!!! kali "取回 Flag 文件"
    ```bash
    curl http://target.lab/private/flag.txt
    ```

该 Flag 文件无需认证即可访问。在真实评估中，你应当记录：`/private/` 目录虽然通过 `robots.txt` 对搜索引擎隐藏，却没有任何访问控制。把路径藏起来不让爬虫看到，并不是安全措施。

### 步骤 8：整理完整报告

一份完整的侦察报告会把所有发现串联在一起。

!!! kali "确认每个已发现目录的状态码"
    ```bash
    # Verify all directories are accessible
    curl -s -o /dev/null -w "%{http_code}" http://target.lab/admin
    curl -s -o /dev/null -w "%{http_code}" http://target.lab/api
    curl -s -o /dev/null -w "%{http_code}" http://target.lab/backup
    curl -s -o /dev/null -w "%{http_code}" http://target.lab/config
    curl -s -o /dev/null -w "%{http_code}" http://target.lab/private
    curl -s -o /dev/null -w "%{http_code}" http://target.lab/uploads
    ```

### 记录你的发现

> **目标主机名：** _______________
>
> **目录枚举：**
>
> | 路径 | 状态码 | 备注 |
> |-----------------|-------------|--------------------------|
> | `/admin`       |            |                         |
> | `/api`         |            |                         |
> | `/backup`      |            |                         |
> | `/config`      |            |                         |
> | `/private`     |            |                         |
> | `/uploads`     |            |                         |
>
> **robots.txt 中禁止的路径：** _______________
>
> **技术栈：**
>
> | 组件 | 取值 |
> |-----------------|--------------------------------------|
> | Web 服务器     |                                     |
> | 语言           |                                     |
> | 框架           |                                     |
> | 应用版本       |                                     |
>
> **响应头分析（`/headers.php`）：**
>
> | 响应头 | 取值 |
> |---------------------|----------------------------------------|
> | `X-Debug-Mode`     |                                       |
> | `X-Internal-Path`  |                                       |
> | `X-Flag-Hint`      |                                       |
>
> **提交方式：** 在练习页面按你恢复出的原样输入 Flag，保留 `OCR{...}` 外壳。
>
> **Flag：** `OCR{_______________}`

### 步骤 9：记录 Flag

在练习提交页面上以 `OCR{________}` 的格式输入来自 `/private/flag.txt` 的 Flag。

---

## 分析问题

**1. 为什么在侦察中遵循结构化流程比随意跑工具更好？**

> 结构化流程能保证完整性，并形成一条发现链。在本练习中，`robots.txt` 把 `/private/` 列为隐藏目录，而 `headers.php` 确认了 Flag 的路径。任何单独一项发现都不足以定位 Flag：是流程把它们连接起来。随意使用工具可能漏掉链条上的某一环，从而使高价值发现始终未被发现。

**2. 为什么 `robots.txt` 不是一种安全机制？**

> `robots.txt` 是一份自愿遵守的约定。它请求行为良好的爬虫不要索引某些路径，但任何 HTTP 客户端都可以直接请求这些路径。把某个目录列进 `robots.txt`，实际上是在向攻击者预告它的存在。在本练习中，`robots.txt` 正是 `/private/` 存在的第一条线索。真正的访问控制需要身份验证，而不是爬虫指令。

**3. 为什么每个发现的端点都应当做响应头分析，而不只是主页面？**

> 不同端点返回不同的响应头。在本练习中，主页面只有常规的信息泄露，而 `/headers.php` 含有指向 Flag 的关键自定义响应头（`X-Internal-Path`、`X-Flag-Hint`）。只分析索引页响应头的测试人员，会错过可能最为严重的端点专属发现。

---

## 关键要点

- **综合侦察**遵循结构化流程，每一步都建立在前一步之上
- **`robots.txt`**是目录发现的富矿：它列出了站点所有者认为敏感的路径
- **多种技术会汇聚到同一个发现**：`robots.txt` 与响应头分析都指向 `/private/`
- **版本文件**（`version.txt`）会明确泄露可对应到 CVE 数据库的技术版本
- **对次级端点（`/headers.php`）做响应头分析**能发现主页面上看不到的问题
- **把路径藏起来不让爬虫看到并不等于安全**：`/private/` 目录对任何 HTTP 客户端都可访问
- **侦察流程是迭代的**：一项技术的发现会为下一步指明目标