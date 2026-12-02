# 练习 L2.2：SSH 用户发现

## 开始之前

- 确认到实验环境的 VPN 连接处于活动状态
- 打开一个终端窗口，确保 SSH 客户端可用
- 开始前先完成练习 L2.1；本实验的技巧建立在其基础之上

## 场景

你为 **FinanceCorp** 进行的渗透测试仍在继续。**James Mitchell** 又提供了一组属于某个员工账户的凭据：`jmitchell:Finance2024#`。James 想知道，如果单个员工账户被攻陷，攻击者能造成多大破坏。你的任务是使用这组凭据登录，并查明该账户能够触达哪些访问权限、特权以及敏感数据。

## 你的目标

- 使用 SSH 以 `jmitchell` 身份登录目标
- 查明该用户的身份、组成员关系以及在系统中的角色
- 探索主目录中的敏感文件，包括隐藏条目
- 检查 sudo 权限，以识别权限提升路径

---

## 背景：认证后的用户枚举

在目标系统上取得 shell 只是开始。登录后的头几分钟应遵循结构化的枚举流程，回答三个问题：

1. **我是谁？**：确定用户身份、数字用户 ID（UID）和组成员关系。

2. **我能做什么？**：检查该账户是否拥有 sudo 特权。拥有不受限制的 sudo 访问权的用户实际上具备 root 级控制能力。

3. **我能找到什么？**：在主目录中寻找配置文件、凭据、SSH 密钥和命令历史。

```mermaid
graph TD
    A[SSH Login] --> B[Identity Check]
    B --> C[Group Membership]
    C --> D[Sudo Permissions]
    D --> E[Home Directory]
    E --> F[Hidden Files]
    F --> G[Credentials & Keys]
```

## 工具入门：用户枚举命令

以下 Linux 命令可用于梳理用户的身份与访问级别。

| 命令 | 用途 | 输出示例 |
|---------|---------|----------------|
| `whoami` | 显示当前用户名 | `jmitchell` |
| `id` | 显示 UID、GID 及所有组 | `uid=1001(jmitchell) gid=1001...` |
| `groups` | 列出所属的组 | `jmitchell sudo finance` |
| `sudo -l` | 列出允许执行的 sudo 命令 | `(ALL : ALL) ALL` |
| `ls -la` | 列出包括隐藏文件在内的所有文件 | `.ssh/ .bash_history ...` |

**解读 `id` 的输出：**

```
uid=1001(jmitchell) gid=1001(jmitchell) \
  groups=1001(jmitchell),27(sudo),1005(finance)
```

- **uid**：数字用户 ID（root 始终为 0）
- **gid**：主组 ID
- **groups**：所有组成员关系；其中 `sudo` 值得注意

---

## 操作步骤

### 步骤 1：启动实验

依次进入 **Exercises**、**Linux**、**Level 2**。找到练习 L2.2，点击 **Launch**，等待状态显示为 **Running**。记录实验面板上显示的**目标 IP**。

### 步骤 2：以 jmitchell 身份认证

!!! kali "以员工账户认证"
    使用员工凭据连接目标。将 `<target_ip>` 替换为实验面板上显示的地址。

    ```bash
    ssh jmitchell@<target_ip>
    ```

    出现提示时，输入下方的口令。登录成功后你会进入到目标上的 `jmitchell` 主目录。

    ```
    Finance2024#
    ```

### 步骤 3：确定你的用户上下文

!!! target "确定你的用户上下文"
    在 SSH 会话中运行以下命令，确定你在系统上是谁。

    ```
    whoami
    ```

    现在获取完整的身份详情：

    ```
    id
    ```

    预期输出：

    ```
    uid=1001(jmitchell) gid=1001(jmitchell)
      groups=1001(jmitchell),27(sudo),1005(finance)
    ```

    注意 `sudo` 组成员身份；该组中的任何用户都可能以 root 身份执行命令。

### 步骤 4：检查 sudo 权限

!!! target "枚举 sudo 权限"
    确定该账户可以以提权方式运行哪些命令。

    ```
    sudo -l
    ```

    出现提示时输入口令 `Finance2024#`。预期输出：

    ```
    User jmitchell may run the following commands
      on fc-prod-web01:
        (ALL : ALL) ALL
    ```

    `(ALL : ALL) ALL` 这一项意味着 `jmitchell` 可以以任意用户身份运行任意命令；即完全的 root 访问权。

### 步骤 5：探索主目录

!!! target "列出主目录"
    列出主目录中的所有文件，包括隐藏条目。

    ```
    ls -la ~
    ```

    仔细查看输出。重点寻找：

    - **`.bash_history`**：包含此前执行过的命令
    - **`.ssh/`**：可能包含用于横向移动的 SSH 密钥
    - **配置文件**：可能保存数据库凭据或 API 密钥

    用 `cat ~/.bash_history` 读取 bash 历史，查看该账户此前运行过什么。

    ```
    cat ~/.bash_history
    ```

### 步骤 6：定位数据库凭据

!!! target "读取数据库配置文件"
    在主目录中查找配置文件，并读取其中保存数据库设置的那个文件。

    ```
    cat ~/db_config.txt
    ```

    预期输出会揭示数据库连接详情：

    ```
    # Database Configuration
    DB_HOST=localhost
    DB_USER=finance_admin
    DB_PASS=F1nanc3_DB_2024
    DB_NAME=financecorp_prod
    ```

    记录数据库用户名和口令；这些凭据也可能直接用于该数据库服务。

### 步骤 7：发现 SSH 密钥

!!! target "枚举 .ssh 目录"
    检查是否存在可用于横向移动到其他系统的 SSH 密钥。

    ```
    ls -la ~/.ssh/
    ```

    预期输出：

    ```
    total 16
    drwx------ 2 jmitchell jmitchell 4096 ...
    -rw------- 1 jmitchell jmitchell 2602 ... id_rsa
    -rw-r--r-- 1 jmitchell jmitchell  571 ... id_rsa.pub
    -rw-r--r-- 1 jmitchell jmitchell  222 ... known_hosts
    ```

    存在一个私钥（`id_rsa`）。查看 `known_hosts` 文件，确认该账户此前连接过哪些服务器。

    ```
    cat ~/.ssh/known_hosts
    ```

    `known_hosts` 中的每一条记录都是一个潜在的横向移动目标。

### 步骤 8：获取 Flag

!!! target "读取 Flag 文件"
    Flag 保存在主目录下的用户目录文件 `user_info.txt` 中。读取它。

    ```
    cat ~/user_info.txt
    ```

    该文件会先输出一行简短的目录标题，随后是 Flag：

    ```
    FinanceCorp User Directory
    Flag: OCR{________}
    ```

    记录 `OCR{...}` 的值以便提交。

### 记录你的发现

> **用户身份**
>
> | 字段 | 值 |
> |-------|-------|
> | 用户名 | __________ |
> | UID | __________ |
> | 主组 | __________ |
> | 全部组 | __________ |
> | Sudo 访问权 | 完全 / 受限 / 无 |
>
> **发现的凭据**
>
> | 来源文件 | 用户名 | 口令 |
> |------------|----------|----------|
> | __________ | __________ | __________ |
>
> **SSH 密钥**
>
> | 密钥类型 | 文件路径 | 已知主机 |
> |----------|-----------|-------------|
> | __________ | __________ | __________ |
>
> **提交方式：** 在练习页面上按你获取到的原样输入 Flag，并保留 `OCR{...}` 外层格式。
>
> **Flag：** `OCR{____________}`

### 步骤 9：记录 Flag

复制 `OCR{...}` 格式的 Flag，在实验平台的指定字段中提交，以完成练习 L2.2。

!!! target "关闭 SSH 会话"
    运行 `exit` 断开与目标的连接。

    ```
    exit
    ```

---

## 分析题

**1. 为什么在渗透测试中，属于 `sudo` 组是一项关键发现？**

??? note "查看答案"

    属于 `sudo` 组意味着用户可以以 root 身份执行命令。攻陷了拥有不受限制 sudo 访问权的账户的攻击者，可以提升至完全的管理控制；读取任意文件、修改系统配置，并在无需利用软件漏洞的情况下访问所有数据。

**2. 攻击者如何利用在已攻陷账户的 `.ssh` 目录中发现的 SSH 私钥？**

??? note "查看答案"

    攻击者可以使用该私钥登录任何在 `authorized_keys` 中列有对应公钥的系统。再结合 `known_hosts` 中揭示该账户此前连接过哪些服务器的记录，攻击者无需额外口令即可在网络中横向移动。

**3. 哪些加固措施可以避免本实验中发现的问题？**

??? note "查看答案"

    管理员应移除不必要的 sudo 特权，并遵循最小权限原则。数据库凭据应存储在加密保管库中，而不是明文文件中。SSH 密钥应使用口令短语保护，`known_hosts` 中的条目也应做哈希处理。

---

## 要点

- **用户枚举是登录后的第一个动作**：运行 `whoami`、`id` 和 `groups` 可立即确认你的访问级别与潜在提升路径
- **sudo 特权决定账户权限的上限**：不受限制的 sudo 访问权会把一次普通用户失陷升级为对系统的完全控制
- **隐藏文件包含高价值数据**：`.bash_history`、`.ssh/` 以及各类点文件中经常保存凭据、密钥和操作历史
- **明文数据库凭据**是一项严重漏洞，它使失陷范围超出操作系统，延伸到应用数据层面
- **SSH 密钥为横向移动提供便利**：单个私钥即可打开对网络中多台系统的访问通道
- **`known_hosts` 文件从目标视角勾勒网络结构**，揭示该已失陷账户此前访问过的系统
