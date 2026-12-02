# 练习 L1.5：NSE 脚本枚举

## 开始之前

- 确认 VPN 连接已建立，能够访问实验网络。
- 你应当已完成练习 L1.1 至 L1.4。
- 你需要一个已安装 Nmap 的终端（NSE 脚本随 Nmap 一同提供）。

## 场景

TechStart Inc 的 Dana Reeves 对你迄今的枚举工作印象深刻，但她想要更深的细节。基础的版本探测只能告诉你"在跑什么"；NSE 脚本则能告诉你"它怎么配置的"。你的任务是使用 Nmap 脚本引擎（NSE）脚本对一台 SSH 服务器进行枚举，查明其主机密钥、支持的认证方式与加密算法。其中某个脚本的输出里藏着一个 Flag，这正说明自动化的深度枚举能挖出基础扫描看不到的信息。

## 你的目标

- 对目标上的 SSH 服务运行 NSE 脚本
- 使用 `ssh-hostkey` 脚本枚举 SSH 主机密钥
- 使用 `ssh-auth-methods` 识别支持的认证方式
- 使用 `ssh2-enum-algos` 列出加密算法
- 在脚本输出中找到隐藏的 Flag

---

## 背景知识：Nmap 脚本引擎

NSE 把 Nmap 从端口扫描器扩展为完整的枚举框架。脚本用 Lua 编写，并划分为多个类别：`auth`、`default`、`discovery`、`vuln`、`brute` 等。每个脚本针对特定服务，提取特定信息。

```mermaid
graph TD
    A[Nmap 核心扫描]
    A --> B[端口发现]
    A --> C[版本探测 -sV]
    A --> D[NSE 脚本 --script]
    D --> E[ssh-hostkey]
    D --> F[ssh-auth-methods]
    D --> G[ssh2-enum-algos]
    E --> H[RSA、ECDSA、ED25519 密钥]
    F --> I[password、publickey 等]
    G --> J[加密算法、MAC、KEX 算法]
```

一次基础的 `-sV` 扫描只能告诉你"OpenSSH 8.9p1"。NSE 脚本能告诉你服务器接受哪些认证方式、支持哪些密码学算法、主机密钥指纹是什么——这些细节在评估配置安全性时都很关键。

## 工具入门：NSE 脚本语法

**运行指定脚本：**

!!! kali "运行单个 NSE 脚本"
    `--script` 参数用于指定针对所选端口运行的一个 NSE 脚本。

    ```bash
    nmap -p 22 --script <script_name> <target_ip>
    ```

    指定脚本的输出会出现在端口条目下方，以 `|` 前缀标示。

**一次运行多个脚本：**

!!! kali "同时运行多个 NSE 脚本"
    用逗号分隔脚本名，即可在一趟扫描中全部运行。

    ```bash
    nmap -p 22 --script ssh-hostkey,\
    ssh-auth-methods,ssh2-enum-algos <target_ip>
    ```

    每个脚本都会在端口下方贡献自己的输出块。

**SSH 常用的 NSE 脚本：**

| 脚本                | 用途                                 |
|---------------------|--------------------------------------|
| `ssh-hostkey`       | 获取 SSH 主机密钥指纹                |
| `ssh-auth-methods`  | 列出接受的认证类型                   |
| `ssh2-enum-algos`   | 枚举支持的算法                       |

**脚本参数（可选）：**

部分脚本通过 `--script-args` 接受参数。

!!! kali "向 NSE 脚本传参"
    例如，设置 `ssh_hostkey=full` 时，`ssh-hostkey` 可以输出完整密钥。

    ```bash
    nmap -p 22 --script ssh-hostkey \
      --script-args ssh_hostkey=full <target_ip>
    ```

    此时输出的不只是指纹，而是每种主机密钥的完整公钥材料。

---

## 操作步骤

### 步骤 1：启动练习

进入 **练习** → **Linux** → **第 1 级**，点击 **启动**，等待状态变为 **运行中**，记下 **目标 IP**。

### 步骤 2：执行基线版本扫描

!!! kali "用版本扫描确认 SSH"
    先做一次基础扫描，确认 SSH 正在运行：

    ```bash
    nmap -p 22 -sV <target_ip>
    ```

    记下版本号。接下来你要比单纯的版本探测深入得多。

### 步骤 3：枚举 SSH 主机密钥

!!! kali "枚举 SSH 主机密钥"
    运行 `ssh-hostkey` 脚本，获取服务器的公钥指纹：

    ```bash
    nmap -p 22 --script ssh-hostkey <target_ip>
    ```

    输出会列出每种密钥类型（RSA、ECDSA、ED25519）及其指纹。这些指纹唯一标识该服务器；若它们意外变化，可能意味着中间人攻击。

### 步骤 4：枚举认证方式

!!! kali "枚举认证方式"
    运行 `ssh-auth-methods` 脚本，查看服务器如何接受登录：

    ```bash
    nmap -p 22 --script ssh-auth-methods <target_ip>
    ```

    预期输出类似：

    ```
    |   Supported authentication methods:
    |     publickey
    |     password
    |_    keyboard-interactive
    ```

    请仔细阅读输出的每一行。Flag 就嵌在 `ssh-auth-methods` 脚本结果中，可能以注释、附加字段或追加在认证方式列表中的值的形式出现。

### 步骤 5：枚举加密算法

!!! kali "枚举加密算法"
    运行 `ssh2-enum-algos` 脚本，列出支持的密码学算法：

    ```bash
    nmap -p 22 --script ssh2-enum-algos <target_ip>
    ```

    输出会显示四个类别：

    - **kex_algorithms**：密钥交换方法
    - **server_host_key_algorithms**：主机密钥类型
    - **encryption_algorithms**：数据加密算法
    - **mac_algorithms**：消息认证码方法

    任意类别中出现弱算法，都是一个潜在的安全发现。

### 步骤 6：同时运行三个脚本

!!! kali "一次运行全部三个脚本"
    为提高效率，把三个脚本合并到一条命令中：

    ```bash
    nmap -p 22 --script ssh-hostkey,\
    ssh-auth-methods,ssh2-enum-algos <target_ip>
    ```

    查看合并后的输出，并与步骤 2 那行版本字符串对比。深度差异十分明显。

### 记录你的发现

> **目标 IP：** _______________
>
> **SSH 版本：** _______________
>
> | 脚本                | 关键发现                       |
> |---------------------|--------------------------------|
> | ssh-hostkey         |                                |
> | ssh-auth-methods    |                                |
> | ssh2-enum-algos     |                                |
>
> **支持的认证方式：**
>
> _______________________________________________
>
> **提交方式：** 在练习页面按你恢复出的原样输入 Flag，保留 `OCR{...}` 外壳。
>
> **Flag：** `OCR{_______________}`

### 步骤 7：记录 Flag

本练习的 Flag 是：

```
OCR{________}
```

在 OCR 平台上提交该 Flag，即可将本次实验标记为完成。

---

## 分析问题

**1. NSE 枚举与基础版本探测有什么不同？**

??? note "展开答案"

    版本探测（`-sV`）通过把 banner 与签名库比对来识别软件名称与版本。NSE 脚本则主动向服务查询具体配置细节——认证方式、支持的算法、密钥指纹——远超 banner 所能揭示的内容。

**2. 安全评估者为什么会关心 SSH 服务器支持哪些认证方式？**

??? note "展开答案"

    如果服务器接受口令认证，它就容易遭受暴力破解；仅限公钥认证的服务器抗性更强。了解被接受的认证方式，有助于评估者判断哪些攻击路径可行，以及该给出哪些加固建议。

**3. 弱加密算法会带来什么安全风险？**

??? note "展开答案"

    弱加密算法与密钥交换算法可能被位于客户端与服务器之间的攻击者破解或降级。如果服务器支持 `diffie-hellman-group1-sha1` 或 `arcfour` 这类已弃用算法，攻击者就可能强制连接使用弱选项，进而截获或解密会话。

---

## 要点

- **NSE 脚本把 Nmap 扩展**为深度枚举工具
- **`ssh-hostkey` 揭示指纹**，可用于验证服务器身份或检测冒充
- **`ssh-auth-methods` 显示登录选项**，直接决定哪些攻击可行
- **`ssh2-enum-algos` 列出密码学选择**，暴露薄弱配置
- **在一条命令中组合多个脚本**既省时间又能最大化信息收集
- **版本探测只是起点，NSE 才是深潜**，这正是基础扫描与专业枚举的分界