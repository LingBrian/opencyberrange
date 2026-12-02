# 练习 7.1：LDAP 服务检测

## 开始之前

在查询目录之前，你需要确认 LDAP 确实在目标上运行。Nmap 可以检测 389 端口上的 LDAP 服务，并识别其背后具体的软件。在 FinanceCorp 实验环境中，目标运行的是 OpenLDAP 的 `slapd` 守护进程，它模拟的是你在 Windows 域控制器上会遇到的目录服务。

## 场景

你正在为 FinanceCorp 进行渗透测试。在范围界定通话中，客户提到他们的环境使用集中式目录服务来进行身份验证和访问控制。你的第一项任务是确认目标服务器上 LDAP 正在运行，并识别软件版本。项目负责人 James Mitchell 要求你在尝试任何查询之前，先记录每一个暴露的服务。

## 你的目标

- 扫描目标上的 389 端口，确认 LDAP 正在监听
- 使用 Nmap 服务版本检测识别 LDAP 的具体实现
- 运行 Nmap 的 LDAP 脚本，从服务中提取更多信息
- 取得嵌入在目录数据中的 Flag

---

## 背景：LDAP 服务指纹识别

检测 LDAP 与你在前几章检测其他服务时遵循相同的模式。389 端口是未加密 LDAP 的知名端口，636 端口则保留给 LDAPS（基于 TLS 的 LDAP）。在大多数内部渗透测试中，你会在 389 端口上遇到 LDAP，因为许多组织并不在内部网络中强制使用加密的 LDAP。

当 Nmap 对 389 端口执行版本检测时，它会发送针对该协议的探测包并读取服务器响应。对于 OpenLDAP，服务横幅通常把守护进程标识为 `slapd`：即独立 LDAP 守护进程。在真实的 Windows 域控制器上，你看到的会是 Microsoft 的 LDAP 实现。

Nmap 还包含一组 LDAP 专用的 NSE（Nmap 脚本引擎）脚本，其功能超出简单的版本检测。`ldap-rootdse` 脚本会查询 root DSE（DSA-Specific Entry，即目录系统代理专用条目），它是每个 LDAP 目录顶部的特殊条目，用于公布服务器支持的能力、支持的 LDAP 版本以及命名上下文。`ldap-search` 脚本则可以对目录执行基础搜索。

```mermaid
graph LR
    A["Nmap 扫描"] --> B["389 端口开放？"]
    B -->|是| C["版本检测"]
    C --> D["slapd / AD LDAP"]
    B -->|否| E["LDAP 未运行"]
    C --> F["NSE 脚本"]
    F --> G["root DSE / 目录数据"]

    style A fill:#4a90d9,color:#fff
    style G fill:#6aaa64,color:#fff
```

## 工具入门：用于 LDAP 的 Nmap

你在前几章已经使用 Nmap 进行端口扫描和服务检测。相同的标志在这里同样适用，只是额外增加了 LDAP 专用脚本。

!!! kali "基础 LDAP 版本检测"
    最简的 LDAP 检测命令会以服务版本探测的方式扫描 389 端口。运行之前请替换成你的目标 IP。

    ```bash
    nmap -p 389 -sV <target_ip>
    ```

    开放端口的输出会在 VERSION 列中给出 LDAP 的具体实现。

!!! kali "使用 NSE 脚本进行 LDAP 检测"
    加入 LDAP 的 NSE 脚本，可以从目录中提取版本横幅之外的结构化数据。

    ```bash
    nmap -p 389 -sV --script=ldap-rootdse,ldap-search <target_ip>
    ```

    脚本输出会显示命名上下文以及服务器返回的任何目录条目。

各标志与脚本的说明如下：

| 标志 / 脚本 | 用途 |
|--------------|---------|
| `-p 389` | 仅扫描 389 端口（LDAP） |
| `-sV` | 探测服务以确定版本信息 |
| `--script=ldap-rootdse` | 查询 root DSE，获取服务器能力与命名上下文 |
| `--script=ldap-search` | 执行基础 LDAP 搜索并返回目录条目 |

**版本检测输出示例：**

```
PORT    STATE SERVICE VERSION
389/tcp open  ldap    OpenLDAP 2.2.X - 2.6.X
```

**NSE 脚本输出示例：**

```
| ldap-rootdse:
|   supportedLDAPVersion: 3
|   namingContexts: dc=financecorp,dc=local
|_  subschemaSubentry: cn=Subschema
```

---

## 操作步骤

### 第 1 步：启动练习

在浏览器中打开平台并启动练习环境。

- 导航到 **练习** → **LDAP 枚举** → **Level 1**
- 在“LDAP 服务检测”上点击**启动**
- 等待状态变为**运行中**
- 记下活动实验视图中显示的**目标 IP**

### 第 2 步：使用版本检测扫描 389 端口

!!! kali "使用版本检测扫描 389 端口"
    对 389 端口运行一次启用服务版本检测的定向 Nmap 扫描：

    ```bash
    nmap -p 389 -sV <target_ip>
    ```

    `-p 389` 标志把扫描限制在 LDAP 端口，`-sV` 则告诉 Nmap 探测该服务并报告其软件名称和版本。你应当看到确认 389 端口开放且正在运行 OpenLDAP 的输出：

    ```
    PORT    STATE SERVICE VERSION
    389/tcp open  ldap    OpenLDAP 2.2.X - 2.6.X
    ```

    如果该端口显示为关闭或被过滤，实验环境可能尚未完全启动。稍等片刻后重新扫描。

### 第 3 步：运行 LDAP NSE 脚本

!!! kali "运行 LDAP NSE 脚本"
    现在用 LDAP 专用脚本运行 Nmap，从目录服务中提取更深层的信息：

    ```bash
    nmap -p 389 -sV --script=ldap-rootdse,ldap-search <target_ip>
    ```

    `ldap-rootdse` 脚本查询服务器的 root DSE 条目，从中可以看到基准 DN（`namingContexts`）以及支持的 LDAP 协议版本。`ldap-search` 脚本执行基础目录搜索并返回它找到的条目。

    请仔细检查脚本输出。`ldap-search` 的结果会包含目录条目，其中可能有组织单位、用户账户或描述性字段。在返回的数据中寻找 Flag。

### 第 4 步：识别关键信息

从合并后的输出中，记录以下细节：

- LDAP 服务名称与版本（例如 OpenLDAP / slapd）
- root DSE 报告的基准 DN（例如 `dc=financecorp,dc=local`）
- 搜索脚本返回的任何用户或组织数据

---

### 记录你的发现

> **Nmap 版本检测输出：**
>
> ```
> (paste your -sV output here)
> ```
>
> **识别到的服务：** ___________________________
>
> **源自 root DSE 的基准 DN：** ___________________________
>
> **NSE 脚本输出（关键条目）：**
>
> ```
> (paste relevant ldap-search output here)
> ```
>
> **提交方式：** 在练习页面上按你恢复出的原样输入 Flag，保留 `OCR{...}` 外层包装。
>
> **Flag：** ___________________________

---

### 第 5 步：记录 Flag

Flag 以 `OCR{<flag_here>}` 格式出现在 Nmap LDAP 脚本返回的目录数据中。复制它，粘贴到平台的**提交 Flag**表单中，然后点击**提交**。

---

## 分析问题

**1. 对于 LDAP 而言，389 端口与 636 端口有什么区别？**

??? note "显示答案"

    389 端口承载未加密的 LDAP 流量。636 端口承载 LDAPS，它把 LDAP 封装在 TLS 加密连接中。在许多内部网络中，LDAP 以未加密方式运行在 389 端口，因为管理员假定内部网络是可信的。与目标位于同一网段的攻击者可以嗅探未加密的 LDAP 流量，从而捕获凭据和目录查询。

**2. 为什么 root DSE 在渗透测试中很重要？**

??? note "显示答案"

    root DSE 是每个服务器都会公开、且无需认证即可访问的特殊 LDAP 条目。它会显示基准 DN（命名上下文）、支持的 LDAP 版本以及服务器能力。了解基准 DN 对于在后续步骤中构造有针对性的 LDAP 查询至关重要。root DSE 本质上就是把目录结构的地图交给任何索要它的人。

**3. 你把该服务识别为 OpenLDAP（slapd）。在真实的 Windows 域控制器上，你预计输出会有哪些不同？**

??? note "显示答案"

    Windows 域控制器报告的会是 Microsoft 的 LDAP 实现，而不是 slapd。root DSE 会包含 Active Directory 特有的属性，例如 `defaultNamingContext`、`rootDomainNamingContext`、`forestFunctionality` 和 `domainControllerFunctionality`。这些额外的属性会暴露 AD 林结构和功能级别，让攻击者获得关于该环境的更多信息。

---

## 关键要点

- LDAP 运行在 389 端口（未加密）和 636 端口（TLS 加密）
- Nmap 的 `-sV` 标志可以把 LDAP 实现识别为 OpenLDAP slapd 或 Microsoft AD LDAP
- `ldap-rootdse` NSE 脚本无需认证即可显示基准 DN 和服务器能力
- `ldap-search` NSE 脚本可以在检测阶段提取目录条目
- 既然你已确认 LDAP 正在运行，下一个练习将测试服务器是否允许匿名查询；这是未经认证的目录枚举的关键
