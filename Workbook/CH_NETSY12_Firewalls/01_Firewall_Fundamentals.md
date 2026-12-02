# 练习 12.1：防火墙基础 —— 控制入站流量

## 开始之前

你应当熟悉基本的 Linux 命令和 SSH。请确保 VPN 已连接并打开终端。本练习从运维视角介绍防火墙概念：你将直接在防火墙上操作，而不是攻击它。

**本练习使用的凭据：**

| 目标 | 用户名 | 密码 |
|--------|----------|----------|
| Meridian 防火墙 | `analyst` | `M3r1d14n_Fw#` |

## 场景

位于达拉斯的医疗咨询公司 Meridian Health Partners 委托 Apex Digital Solutions 开发一套患者接诊 Web 应用。作为合同的一部分，Apex 在 Meridian 的网络网段上获得了一台开发服务器，用于对内部 Web 服务器进行测试。

你的 SOC 团队标记了源自 Apex 开发服务器的异常流量：端口扫描、数据库连接尝试，以及看起来像反向 shell 回连的流量。来源可能是被入侵的开发者工作站、内部恶意员工，也可能是粗疏的开发工具链。

James Whitfield（网络安全负责人）把你叫了过来：“你得盯着防火墙。到 Web 服务器的 HTTP 和 HTTPS 没问题，那在合同范围内。其他一切都必须关掉。”

## 你的目标

- 解释防火墙的作用，以及它为何位于网络网段之间
- 通过 SSH 登录防火墙，并使用监控工具观察实时流量
- 识别 iptables 规则的构成（链、协议、端口、动作）
- 编写 FORWARD 链规则，允许 HTTP/HTTPS 并阻止其他所有流量
- 通过观察流量监控从 ALLOW 变为 DROP，验证规则确实生效

---

## 背景：什么是防火墙？

防火墙是一种网络设备（或软件），它检查流量，并依据一组规则决定对每个数据包是**允许**还是**阻止**。它充当网络网段之间的守门人。没有防火墙时，网络上的任何设备都能访问其他任何设备上的任何服务。有了防火墙，管理员可以决定哪些流量被允许、哪些被静默丢弃。

```mermaid
graph LR
    A["外部网络<br/>（Apex 开发服务器）"] -->|"全部流量"| B["防火墙<br/>（规则所在）"]
    B -->|"允许的流量<br/>（HTTP、HTTPS）"| C["内部网络<br/>（Web 服务器）"]
    B -.->|"被阻止的流量<br/>（SSH、MySQL 等）"| D["丢弃"]

    style B fill:#e67e22,color:#fff
    style D fill:#e74c3c,color:#fff
    style C fill:#27ae60,color:#fff
```

**关键概念：**

| 术语 | 含义 |
|------|---------|
| 包过滤 | 防火墙检查每个数据包的头部（源 IP、目标 IP、协议、端口），并与规则进行比对 |
| FORWARD 链 | 在 iptables 中，FORWARD 链处理*穿过*防火墙的流量（而非发往防火墙本身的流量） |
| 默认策略 | 未匹配任何规则的流量会如何处理（通常是 ACCEPT 或 DROP） |
| 首条匹配生效 | iptables 自上而下评估规则，并应用*第一条*匹配该数据包的规则所指定的动作 |

## iptables 规则的构成

每条 iptables 规则都由以下部分组成：

```
sudo iptables -A FORWARD -p tcp --dport 80 -j ACCEPT
             |    |        |  |      |       |    |
             |    |        |  |      |       |    +-- Action: ACCEPT, DROP, or REJECT
             |    |        |  |      |       +------- Jump (take this action)
             |    |        |  |      +--------------- Destination port
             |    |        |  +---------------------- Protocol (tcp, udp, icmp)
             |    |        +------------------------- Match specification
             |    +---------------------------------- Chain (INPUT, OUTPUT, FORWARD)
             +--------------------------------------- Append rule to chain
```

| 组成部分 | 标志 | 作用 | 示例 |
|-----------|------|---------|----------|
| 链 | （位置参数） | 规则应用的位置 | `INPUT`（发往本机）、`OUTPUT`（发自本机）、`FORWARD`（穿过本机） |
| 协议 | `-p` | 匹配协议类型 | `tcp`、`udp`、`icmp` |
| 源 IP | `-s` | 匹配源地址 | `10.100.2.23`、`192.168.0.0/24` |
| 目标端口 | `--dport` | 匹配目标端口 | `80`、`443`、`3306` |
| 动作 | `-j` | 对匹配流量执行的操作 | `ACCEPT`、`DROP`、`REJECT` |

**ACCEPT** 放行数据包。**DROP** 静默丢弃它（发送方收不到任何响应，只能等待超时）。**REJECT** 向发送方返回 ICMP 错误，明确告知其连接被拒绝。在多数生产环境中更倾向于使用 DROP，因为它向潜在攻击者泄露的信息更少。

## 工具入门：iptables 命令

你会在整个操作流程中使用这些命令。遇到每条命令时都会结合上下文说明，这张表则作为快速参考。

| 命令 | 作用 |
|---------|-------------|
| `sudo iptables -L FORWARD -n -v --line-numbers` | 列出 FORWARD 链中的所有规则，并显示数据包计数和行号 |
| `sudo iptables -A FORWARD -p tcp --dport 80 -j ACCEPT` | 追加一条规则，允许 TCP 80 端口流量 |
| `sudo iptables -A FORWARD -j DROP` | 追加一条兜底规则，丢弃所有未匹配的流量 |
| `sudo iptables -F FORWARD` | 清空（删除）FORWARD 链中的所有规则 |
| `sudo monitor` | 实验专用工具：显示实时流量，并以颜色区分 ALLOW/DROP 判定结果 |
| `sudo check-rules` | 实验专用工具：校验你的规则集，正确时显示 Flag |

**列表命令的标志说明：**

- `-L FORWARD` - 专门列出 FORWARD 链中的规则
- `-n` - 以数字形式显示 IP 和端口（跳过 DNS 查询，速度更快）
- `-v` - 详细输出（显示每条规则的数据包和字节计数）
- `--line-numbers` - 为每条规则编号，便于按位置引用

---

## 操作流程

### 第 1 步：启动练习

在浏览器中打开平台并启动练习环境。

- 进入**课程**视图，找到第 12 周的作业
- 在“防火墙基础”上点击**启动**
- 等待状态变为**运行中**
- 记下活动实验视图中显示的目标 IP

你会在实验网络中看到三台主机：

| 主机 | 角色 | IP 偏移 |
|------|------|-----------|
| Meridian 防火墙 | 你的工作台（在此处 SSH） | .10 |
| Apex 开发服务器 | 第三方流量来源 | .23 |
| Meridian Web 服务器 | 受保护资产 | .47 |

防火墙位于开发服务器和 Web 服务器之间。你的任务是配置它，使只有合法流量（HTTP 和 HTTPS）能够到达 Web 服务器。

### 第 2 步：扫描网络

在连接防火墙之前，先从 Kali 扫描实验网段，了解正在运行的服务。扫描能让你从外部视角看清网络情况。

!!! kali "对实验网段运行服务版本扫描"
    将 `<subnet>` 替换为活动实验视图中显示的网段（例如 `10.100.2.0/24`）。

    ```bash
    nmap -sV <subnet>
    ```

你应该会在输出中看到三台主机。注意哪些服务是可见的：

- **防火墙**（.10）在 22 端口开放 SSH，你将通过它连接并配置防火墙。
- **Apex 开发服务器**（.23）可能显示没有开放端口，或所有端口都关闭。它是流量来源，不是目标。
- **Web 服务器**（.47）开放了多个端口：22（SSH）、80（HTTP）、443（HTTPS）、3306（MySQL）、4444 和 8080。这些正是你的主管所关注的服务。应只有 80 和 443 可被访问。

> **你观察到了什么？** Web 服务器上开放了多少个端口？哪些是合法的业务服务，哪些可疑？继续之前先记录你的观察结果。

### 第 3 步：SSH 登录防火墙

现在连接防火墙，开始配置。

!!! kali "通过 SSH 连接防火墙"
    将 `<firewall_ip>` 替换为扫描结果中防火墙的 IP（偏移为 .10 的主机）。

    ```bash
    ssh analyst@<firewall_ip>
    ```

    出现提示时接受主机密钥指纹（`yes`），然后输入密码：`M3r1d14n_Fw#`

登录后，你就直接在防火墙上操作了。你在此运行的每条 iptables 命令都会改变这台设备允许通过哪些流量。

### 第 4 步：观察流量（添加规则前）

防火墙有一个专用监控工具，可实时显示流经网络的流量。现在运行它，看看 Apex 开发服务器正在发送什么。

!!! target "在防火墙上运行流量监控"
    ```bash
    sudo monitor
    ```

    观察输出 20-30 秒。你应该会看到不断重复的流量条目：

    <pre class="monitor-output"><span class="dim"> TIME      VERDICT  SOURCE                                       PROTO  INFO</span>
    <span class="dim"> ───────── ──────── ──────────────────────────────────────────── ────── ──────────────────────</span>
     15:04:12  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:52341 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
     15:04:14  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:51982 -> &lt;subnet&gt;.47:<span class="port">443</span>         TCP    HTTPS request
     15:04:17  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:49301 -> &lt;subnet&gt;.47:<span class="port">22</span>          TCP    SSH connection attempt
     15:04:19  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:60112 -> &lt;subnet&gt;.47:<span class="port">3306</span>        TCP    MySQL database probe
     15:04:21  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:53219 -> &lt;subnet&gt;.47:<span class="port">4444</span>        TCP    Reverse shell callback
     15:04:24  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:61455 -> &lt;subnet&gt;.47:<span class="port">8080</span>        TCP    Suspicious C2 traffic</pre>

    按 **Ctrl+C** 停止监控。

**解读输出：** 每一行代表一次从 Apex 开发服务器（.23）到 Web 服务器（.47）的连接尝试。绿色的 `ALLOW` 判定表示防火墙正在放行该流量。当前*所有*流量都被允许，因为防火墙尚未配置任何规则。

注意流量类型。80（HTTP）和 443（HTTPS）是合法的，属于 Apex 合同范围。但 22（SSH）、3306（MySQL）、4444（常见的反向 shell 端口）和 8080（常见的 C2 回连端口）未经授权。这些端口承载的正是你的主管希望阻止的流量。

??? question "为什么没有任何规则时所有流量都被允许？"
    当 FORWARD 链没有规则时，iptables 使用其**默认策略**。默认策略是 ACCEPT，意味着任何未匹配规则的数据包都会被放行。结果实际上是一个敞开状态的防火墙：它存在于网络中，却不提供任何保护。

### 第 5 步：检查当前防火墙规则

编写新规则之前，先核实防火墙的当前状态。永远不要假设防火墙是空的；务必先检查。

!!! target "查看防火墙上的 FORWARD 链规则"
    ```bash
    sudo iptables -L FORWARD -n -v --line-numbers
    ```

你应该会看到一个空链，默认策略为 ACCEPT：

```
Chain FORWARD (policy ACCEPT 0 packets, 0 bytes)
num   pkts bytes target     prot opt in     out     source               destination
```

**解读这段输出：**

- `policy ACCEPT` - 默认策略。任何未匹配规则的数据包都会被接受。
- `0 packets, 0 bytes` - 没有任何流量匹配到规则（因为还没有规则）。
- 表头下方的表格为空，确认 FORWARD 链中没有任何规则。

空链列表印证了监控工具显示的情况：防火墙完全敞开。

### 第 6 步：编写第一条规则 —— 允许 HTTP

现在开始构建防火墙策略。第一条规则允许 HTTP 流量（80 端口）穿过防火墙。

!!! target "允许 HTTP 流量穿过防火墙"
    ```bash
    sudo iptables -A FORWARD -p tcp --dport 80 -j ACCEPT
    ```

**拆解这条命令：**

| 部分 | 含义 |
|------|---------|
| `sudo` | 以 root 权限运行（修改防火墙所必需） |
| `iptables` | Linux 防火墙管理工具 |
| `-A FORWARD` | 在 **FORWARD** 链末尾**追加**一条规则 |
| `-p tcp` | 仅匹配 **TCP** 协议数据包（HTTP 使用 TCP） |
| `--dport 80` | 匹配**目标端口**为 80 的数据包 |
| `-j ACCEPT` | **跳转**到 ACCEPT 动作（放行数据包） |

现在验证规则已添加：

!!! target "确认规则已出现在 FORWARD 链中"
    ```bash
    sudo iptables -L FORWARD -n -v --line-numbers
    ```

你应该会在链中看到一条规则：

```
Chain FORWARD (policy ACCEPT 0 packets, 0 bytes)
num   pkts bytes target     prot opt in     out     source               destination
1        0     0 ACCEPT     tcp  --  *      *       0.0.0.0/0            0.0.0.0/0            tcp dpt:80
```

**解读这段输出：**

- `num 1` - 这是第一条（也是唯一一条）规则
- `ACCEPT` - 数据包匹配时执行的动作
- `tcp` - 该规则匹配的协议
- 源和目标列中的 `0.0.0.0/0` 都表示“任意 IP 地址”
- `tcp dpt:80` - 匹配目标端口为 80 的 TCP 数据包
- `pkts 0` - 尚无数据包匹配（计数在规则创建时从零开始）

> **你观察到了什么？** 规则已就位，但尚未匹配任何流量。这是正常的：只有真实数据包通过时计数才会增加。

### 第 7 步：允许 HTTPS

Web 服务器还在 443 端口（HTTPS）提供加密流量。为该端口添加第二条 ACCEPT 规则。

!!! target "允许 HTTPS 流量穿过防火墙"
    ```bash
    sudo iptables -A FORWARD -p tcp --dport 443 -j ACCEPT
    ```

除端口号外，HTTPS 规则与 HTTP 规则完全相同。`-A` 标志把规则追加到链末尾，因此它成为第 2 条规则。

验证两条规则都已存在：

!!! target "确认两条规则都已列出"
    ```bash
    sudo iptables -L FORWARD -n -v --line-numbers
    ```

你现在应该会看到两条规则：

```
num   pkts bytes target     prot opt in     out     source               destination
1        0     0 ACCEPT     tcp  --  *      *       0.0.0.0/0            0.0.0.0/0            tcp dpt:80
2        0     0 ACCEPT     tcp  --  *      *       0.0.0.0/0            0.0.0.0/0            tcp dpt:443
```

此时，HTTP 和 HTTPS 流量会被规则 1 和规则 2 接受。但其他所有流量*同样*仍被允许，因为默认策略是 ACCEPT。你还需要一条规则来堵住这个缺口。

### 第 8 步：阻止其他所有流量

兜底 DROP 规则是最重要的一条规则。没有它，上面两条 ACCEPT 规则就毫无意义，因为默认策略本来就会允许一切。

!!! target "添加兜底 DROP 规则"
    ```bash
    sudo iptables -A FORWARD -j DROP
    ```

**拆解这条命令：**

| 部分 | 含义 |
|------|---------|
| `-A FORWARD` | 追加到 FORWARD 链（成为第 3 条规则） |
| `-j DROP` | 静默丢弃数据包 |
| （没有 `-p` 或 `--dport`） | 未指定协议或端口，因此该规则匹配**每个数据包** |

由于 iptables 自上而下处理规则并采用首条匹配生效，每个数据包的处理过程如下：

1. 它是发往 80 端口的 TCP 吗？规则 1 匹配。**ACCEPT。**
2. 它是发往 443 端口的 TCP 吗？规则 2 匹配。**ACCEPT。**
3. 其他情况？规则 3 匹配（它匹配一切）。**DROP。**

这样的顺序用规则构建出**默认拒绝策略**。三条规则合起来表达的是：“允许 HTTP 和 HTTPS。阻止其他一切。”

### 第 9 步：用监控工具验证（添加规则后）

现在实时观察规则带来的效果。

!!! target "再次运行监控并观察变化"
    ```bash
    sudo monitor
    ```

    观察 20-30 秒。现在的输出应该看起来完全不同：

    <pre class="monitor-output"> 15:08:12  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:49301 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
     15:08:14  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:49302 -> &lt;subnet&gt;.47:<span class="port">443</span>         TCP    HTTPS request
     15:08:17  <span class="drop">DROP    </span> &lt;subnet&gt;.23:49303 -> &lt;subnet&gt;.47:<span class="port">22</span>          TCP    SSH connection attempt
     15:08:19  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:49306 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
     15:08:21  <span class="drop">DROP    </span> &lt;subnet&gt;.23:49304 -> &lt;subnet&gt;.47:<span class="port">3306</span>        TCP    MySQL database probe
     15:08:24  <span class="drop">DROP    </span> &lt;subnet&gt;.23:49305 -> &lt;subnet&gt;.47:<span class="port">4444</span>        TCP    Reverse shell callback
     15:08:27  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:49308 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
     15:08:29  <span class="drop">DROP    </span> &lt;subnet&gt;.23:49307 -> &lt;subnet&gt;.47:<span class="port">8080</span>        TCP    Suspicious C2 traffic</pre>

    按 **Ctrl+C** 停止。

**解读输出：** 将其与你在第 4 步看到的结果对比。HTTP 和 HTTPS 条目仍然是绿色的 `ALLOW`，这是正确的，因为合同授权了这些流量。但 SSH、MySQL、反向 shell 和 C2 条目现在变成了红色的 `DROP`。你的防火墙规则正在生效。

> **发生了什么变化？** 添加规则前，每一行都是 `ALLOW`。添加规则后，只有 HTTP（80）和 HTTPS（443）被允许。防火墙现在履行了它的职责：放行合法流量，阻止其他一切。

### 第 10 步：检查数据包计数器

iptables 中的数据包计数器可以证明你的规则正在实际匹配流量。在生产环境中，计数器正是你验证防火墙确实在工作、而不只是配置完毕的方式。

!!! target "查看每条规则已捕获多少数据包"
    ```bash
    sudo iptables -L FORWARD -n -v --line-numbers
    ```

你的输出现在应显示非零的数据包计数：

```
num   pkts bytes target     prot opt in     out     source               destination
1       12   720 ACCEPT     tcp  --  *      *       0.0.0.0/0            0.0.0.0/0            tcp dpt:80
2        4   240 ACCEPT     tcp  --  *      *       0.0.0.0/0            0.0.0.0/0            tcp dpt:443
3       16   960 DROP       all  --  *      *       0.0.0.0/0            0.0.0.0/0
```

**解读这段输出：**

- 规则 1（`ACCEPT tcp dpt:80`）：匹配 12 个数据包。这些是来自开发服务器的合法 HTTP 连接。
- 规则 2（`ACCEPT tcp dpt:443`）：匹配 4 个数据包。合法的 HTTPS 流量。
- 规则 3（`DROP all`）：匹配 16 个数据包。这 16 个数据包就是每一次未经授权的连接尝试（SSH、MySQL、反向 shell、C2 回连），它们被静默丢弃。

`bytes` 列显示匹配流量的总大小。`pkts` 列通常更有用，因为它告诉你发生了多少次独立的连接尝试。

> **为什么计数器重要？** 在生产环境中，你会用这些计数器来验证防火墙确实在主动阻断流量，而不只是完成了配置。一条 DROP 规则运行数小时后仍然是零数据包，可能意味着该规则从未被执行到（规则顺序问题），或者你预期要阻止的流量根本没有到达。

### 第 11 步：校验并获取 Flag

当你确信规则正确后，运行校验器：

!!! target "运行规则校验器"
    ```bash
    sudo check-rules
    ```

校验器会执行四项检查：

1. **HTTP 已允许** - 是否存在针对 TCP 80 端口的 ACCEPT 规则？
2. **HTTPS 已允许** - 是否存在针对 TCP 443 端口的 ACCEPT 规则？
3. **默认丢弃** - 是否存在兜底 DROP 规则？
4. **规则顺序** - ACCEPT 规则是否位于 DROP 规则之前？

如果所有检查都通过，校验器会显示 Flag。如果有检查未通过，它会准确告诉你哪里错了以及如何修复。修改之前请仔细阅读错误信息。

在平台上提交 Flag 以完成练习。

---

## 分析问题

??? question "1. 如果把 DROP 规则放在 ACCEPT 规则之前会发生什么？"
    所有流量都会被丢弃，包括 HTTP 和 HTTPS。防火墙自上而下处理规则，采用**首条匹配生效**。如果第一条是不限端口或协议的全量 DROP 规则，它会在任何 ACCEPT 规则被评估之前匹配每个数据包。你的 ACCEPT 规则虽然存在于链中，但永远不会生效。规则顺序不是表面功夫，它决定实际行为。

??? question "2. DROP 和 REJECT 有什么区别？"
    **DROP** 静默丢弃数据包。发送方收不到任何响应，只能等待超时（TCP 中通常为 30-60 秒）。**REJECT** 会向发送方返回 ICMP“端口不可达”或 TCP RST，立即告知其连接被拒绝。面向外部的流量更倾向于使用 DROP，因为它泄露的信息更少：扫描网络的攻击者无法区分某个端口是被丢弃还是主机根本不存在。REJECT 有时用于内部网络，那里的场景更看重快速错误反馈而非隐蔽性。

??? question "3. 为什么使用 FORWARD 链而不是 INPUT？"
    iptables 针对不同流量方向有三个内置链。**INPUT** 处理发往防火墙本身的流量（例如你在 22 端口上的 SSH 连接）。**OUTPUT** 处理由防火墙发出的流量。**FORWARD** 处理从一个网络接口*穿过*防火墙到另一个接口的流量。在本练习中，流量从 Apex 开发服务器穿过防火墙到达 Web 服务器，因此 FORWARD 链才是过滤它的正确位置。如果你把这些规则写在 INPUT 链上，它们会影响发往防火墙本身的流量（可能中断你的 SSH 会话），并且完全不会过滤开发服务器与 Web 服务器之间的流量。

??? question "4. Apex 开发服务器正在向 4444 端口发送流量。为什么这值得警惕？"
    4444 端口是 Metasploit 反向 shell 处理器（meterpreter）的默认端口。虽然合法服务在技术上也可能使用 4444 端口，但该端口与后渗透工具的关联性太强，看到发往它的流量就是一个明显的危险信号。结合其他可疑流量（22 端口上的 SSH 暴力破解尝试、3306 端口上的 MySQL 探测，以及 8080 端口上 C2 风格的回连），这种模式表明该开发服务器可能已被入侵，或被用于超出合同范围的未授权测试。

??? question "5. 添加 DROP 规则后，你到防火墙的 SSH 连接仍然可用。为什么？"
    你的 SSH 连接是发往防火墙本身的（防火墙 IP 的 22 端口）。该流量进入 **INPUT** 链，而不是 FORWARD 链。你的 DROP 规则位于 FORWARD 链，只影响*穿过*防火墙前往其他主机的流量。发往防火墙本身的流量由 INPUT 链处理，而 INPUT 链有自己的默认 ACCEPT 策略。理解链的概念在这里很重要：一条链上的规则不会影响由另一条链处理的流量。

---

## 记录你的发现

> **添加规则前观察到的流量（来自监控输出）：**
>
> | 端口 | 协议 | 描述 | 是否合法？ |
> |------|----------|-------------|-------------|
> | 80 | TCP | HTTP 请求 | |
> | 443 | TCP | HTTPS 请求 | |
> | 22 | TCP | SSH 连接尝试 | |
> | 3306 | TCP | MySQL 数据库探测 | |
> | 4444 | TCP | 反向 shell 回连 | |
> | 8080 | TCP | 可疑 C2 流量 | |
>
> **最终的 iptables 规则（粘贴 `sudo iptables -L FORWARD -n -v --line-numbers` 的输出）：**
>
> ```
> (paste here)
> ```
>
> **运行监控 1 分钟后的数据包计数器：**
>
> | 规则 # | 目标 | 协议 | 目标端口 | 数据包 | 字节 |
> |--------|--------|----------|-----------|---------|-------|
> | 1 | | | | | |
> | 2 | | | | | |
> | 3 | | | | | |
>
> **“添加规则前”和“添加规则后”的监控输出之间发生了什么变化？**
>
>
>
> **如何提交：** 在练习页面上按你恢复出的原样输入 Flag，保留 `OCR{...}` 外壳。
>
> **Flag:** `OCR{________________________________}`
