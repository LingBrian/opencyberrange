# 练习 12.2：防火墙策略加固——纵深防御

## 开始之前

你应当已经完成练习 12.1（防火墙基础）。练习 12.2 沿用相同的场景与拓扑。你会在阶段一中独立编写 iptables 规则（巩固已学内容），然后在阶段二学习有关策略设计与规则顺序的新概念。你的 VPN 必须处于已连接状态，终端也已打开。

**本练习的凭据：**

| 目标 | 用户名 | 密码 |
|--------|----------|----------|
| Meridian Firewall | `analyst` | `M3r1d14n_Fw#` |

## 场景

在你锁定 Meridian Health Partners 的防火墙、封禁来自 Apex Digital Solutions 的未授权流量两周之后，事态升级了。James Whitfield（网络安全负责人）召集了一次紧急会议。

“上次挡住 Apex 的流量，做得不错。但问题在于：这次只封禁了他们的开发服务器。如果另一个承包商、一位使用访客 Wi-Fi 的来访者，或者一台已被攻陷的内部主机开始发送同类流量，就没有任何防护了。规则只针对一个 IP 地址，这是被动应对，不是主动防御。”

你的任务分为两个阶段：

1. **阶段一：** 使用基于源的规则封禁 Apex 开发服务器（巩固练习 12.1 的技能，并新增用于源过滤的 `-s` 标志）
2. **阶段二：** 用通用的默认拒绝策略替换这些规则，保护 Web 服务器免受*任何*来源的流量，而不只是已知的恶意方

## 你的目标

- 使用 `-s` 标志编写基于源的 iptables 规则
- 解释为什么仅靠基于源的封禁并不充分
- 构建通用的默认拒绝 FORWARD 策略，抵御任何来源
- 说明对「首条匹配即生效」的规则处理顺序的理解
- 诊断并修复规则顺序破坏既定策略的错误规则集

---

## 背景：被动与主动的防火墙策略

防火墙规则设计有两种根本方法。理解二者的差异，对于构建能经受真实环境考验的策略至关重要。

### 方法一：被动（黑名单）

封禁来自已知恶意源的流量，其余默认全部允许。

```
iptables -A FORWARD -s <subnet>.23 -j DROP     # Block Apex
# Everything else is allowed by the default ACCEPT policy
```

黑名单方法就像夜店门口拿着禁入名单的保安：不在名单上的人直接走进去。如果出现一个不在名单上的新捣乱者，他同样能进去。你始终是在威胁出现之后才做出反应。

### 方法二：主动（白名单 / 默认拒绝）

只允许明确需要的流量，其余全部封禁。

```
iptables -A FORWARD -p tcp --dport 80 -j ACCEPT   # Allow HTTP from anyone
iptables -A FORWARD -p tcp --dport 443 -j ACCEPT  # Allow HTTPS from anyone
iptables -A FORWARD -j DROP                        # Block everything else
```

白名单方法就像一栋有访客名单的大楼：只有具备明确理由的人才被允许进入，其他人无论身份如何都被拒之门外。新的威胁因为不在访客名单上而被自动封禁。

```mermaid
graph TD
    A["被动策略<br/>（封禁已知恶意源）"] --> B["封禁 Apex 开发服务器"]
    A --> C["不封禁<br/>未知攻击者"]
    A --> D["每出现一个新威胁<br/>就必须新增一条规则"]

    style A fill:#e74c3c,color:#fff
```

---

```mermaid
graph TD
    E["主动策略<br/>（只允许已知良好流量）"] --> F["仅允许 HTTP/HTTPS"]
    E --> G["封禁来自任何来源的<br/>所有其它流量"]
    E --> H["新威胁被<br/>自动封禁"]

    style E fill:#27ae60,color:#fff
```

主动方法被称为**纵深防御**，因为它不依赖「知道攻击者是谁」。它定义合法流量应当是什么样子，并封禁所有不符合这一特征的流量。在生产环境中，默认拒绝是标准做法，因为它「失效即安全」：如果你忘了添加某条规则，流量会被封禁，而不是被放行。

## 新概念：基于源的规则（-s 标志）

在练习 12.1 中，你的规则只依据目的端口匹配流量。`-s` 标志增加了另一个维度：按发送方的源 IP 地址匹配。

```bash
sudo iptables -A FORWARD -s <subnet>.23 -p tcp --dport 22 -j DROP
```

**逐部分解析这条命令：**

| 部分 | 含义 |
|------|---------|
| `-s <subnet>.23` | 匹配**来自**该特定源 IP 的数据包 |
| `-p tcp --dport 22` | 匹配目的端口为 22（SSH）的 TCP 数据包 |
| `-j DROP` | 静默丢弃匹配的数据包 |

这条规则**只封禁来自 <subnet>.23**（Apex 开发服务器）的 SSH 流量。来自任何其它 IP 地址的完全相同 SSH 流量都会未经任何处理地穿过防火墙。

| 标志 | 用途 | 示例 |
|------|---------|---------|
| `-s <ip>` | 匹配单个源主机 | `-s 10.100.2.23` |
| `-s <cidr>` | 匹配整个源网段 | `-s 192.168.0.0/24` |
| （无 `-s` 标志） | 匹配任何源 | 等价于 `-s 0.0.0.0/0` |

## 规则顺序陷阱

规则顺序是本练习中最重要的概念。iptables **从上到下**处理规则，并采用**首条匹配的规则**。一旦某个数据包匹配到一条规则，处理就停止，不会再评估后续规则。你编写规则的顺序完全决定了防火墙的行为。

**正确顺序（按预期生效）：**

```
Rule 1: ACCEPT tcp dpt:80     <- HTTP packet arrives, matches here. ACCEPTED. Stop.
Rule 2: ACCEPT tcp dpt:443    <- HTTPS packet arrives, matches here. ACCEPTED. Stop.
Rule 3: DROP   all            <- SSH packet arrives, matches here. DROPPED. Stop.
```

**错误顺序（完全失效）：**

```
Rule 1: DROP   all            <- HTTP packet arrives, matches here. DROPPED. Stop.
Rule 2: ACCEPT tcp dpt:80     <- Never reached. This rule might as well not exist.
Rule 3: ACCEPT tcp dpt:443    <- Never reached.
```

在错误顺序中，第 1 行的 DROP 规则没有协议或端口匹配条件，因此它匹配*每一个*数据包。HTTP、HTTPS、SSH，所有流量都在规则 1 处被丢弃。规则 2 和 3 永远不会被评估。当你列出规则时，防火墙看起来配置正确，但它封禁了所有流量，包括你原本打算允许的流量。

错误的规则顺序是生产环境中最常见的防火墙配置错误。管理员添加了一条规则，策略就失效了，而原因并不明显，因为列出规则时它们看起来都正确。错误在于*顺序*，而不在单条规则本身。

---

## 操作步骤

### 阶段一：基于源的封禁（强化练习）

在本阶段中，你将使用基于源的规则封禁 Apex 开发服务器。阶段一强化练习 12.1 的规则编写技能，并引入 `-s` 标志。

### 步骤 1：启动并连接

从课程页面启动练习。实验运行后，从 Kali 扫描网段以识别主机，然后 SSH 登录防火墙。

!!! kali "扫描实验网段以确认拓扑"
    ```bash
    nmap -sV <subnet>
    ```

    你应该看到与练习 12.1 相同的三台主机：防火墙（.10）、Apex 开发服务器（.23）和 Web 服务器（.47）。记下开发服务器的完整 IP 地址；基于源的规则会用到它。

!!! kali "SSH 登录防火墙"
    ```bash
    ssh analyst@<firewall_ip>
    ```

    密码：`M3r1d14n_Fw#`

### 步骤 2：观察当前流量

!!! target "启动流量监控"
    ```bash
    sudo monitor
    ```

确认你看到来自 Apex 开发服务器的合法与可疑流量混合出现。因为防火墙还没有任何规则，所有条目都应显示 ALLOW：

<pre class="monitor-output"><span class="dim"> TIME      VERDICT  SOURCE                                       PROTO  INFO</span>
<span class="dim"> ───────── ──────── ──────────────────────────────────────────── ────── ──────────────────────</span>
 15:04:12  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:52341 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
 15:04:14  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:51982 -> &lt;subnet&gt;.47:<span class="port">443</span>         TCP    HTTPS request
 15:04:17  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:49301 -> &lt;subnet&gt;.47:<span class="port">22</span>          TCP    SSH connection attempt
 15:04:19  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:60112 -> &lt;subnet&gt;.47:<span class="port">3306</span>        TCP    MySQL database probe
 15:04:21  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:53219 -> &lt;subnet&gt;.47:<span class="port">4444</span>        TCP    Reverse shell callback
 15:04:24  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:61455 -> &lt;subnet&gt;.47:<span class="port">8080</span>        TCP    Suspicious C2 traffic</pre>

记下输出中开发服务器的 IP 地址（每一行里的源地址）。下一步会用到这个确切的 IP。按 **Ctrl+C** 停止。

### 步骤 3：编写基于源的 DROP 规则

现在封禁来自 Apex 开发服务器的特定可疑端口。与练习 12.1 中规则匹配任何来源不同，这些规则使用 `-s` 精确指向某一台特定主机。

!!! target "封禁来自 Apex 开发服务器的可疑流量"
    把 `<apex_ip>` 替换为监控输出中开发服务器的实际 IP 地址（例如 `10.100.2.23`）。

    ```bash
    sudo iptables -A FORWARD -s <apex_ip> -p tcp --dport 22 -j DROP
    sudo iptables -A FORWARD -s <apex_ip> -p tcp --dport 3306 -j DROP
    sudo iptables -A FORWARD -s <apex_ip> -p tcp --dport 4444 -j DROP
    sudo iptables -A FORWARD -s <apex_ip> -p tcp --dport 8080 -j DROP
    ```

**每条规则的作用：**

| 规则 | 源 | 端口 | 说明 |
|------|--------|------|-------------|
| 1 | Apex 开发服务器 | 22 | 封禁来自 Apex 的 SSH 暴力破解尝试 |
| 2 | Apex 开发服务器 | 3306 | 封禁来自 Apex 的 MySQL 数据库探测 |
| 3 | Apex 开发服务器 | 4444 | 封禁来自 Apex 的反向 shell 回连 |
| 4 | Apex 开发服务器 | 8080 | 封禁来自 Apex 的 C2 流量 |

注意你*没有*为端口 80 和 443 添加 DROP 规则。合同允许来自 Apex 的 HTTP 与 HTTPS 流量，因此这些连接应保持开放。

验证你的规则：

!!! target "列出 FORWARD 链以确认四条规则"
    ```bash
    sudo iptables -L FORWARD -n -v --line-numbers
    ```

你应该看到四条规则，源列中都是 Apex 开发服务器的 IP，目标为 DROP。目的列显示 `0.0.0.0/0`（任意目的），每条规则都限定到某个具体端口。

### 步骤 4：用监控验证阶段一

!!! target "运行监控查看规则的影响"
    ```bash
    sudo monitor
    ```

你现在应该看到 ALLOW 与 DROP 混合出现：

<pre class="monitor-output"> 15:10:12  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:49301 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
 15:10:14  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:49302 -> &lt;subnet&gt;.47:<span class="port">443</span>         TCP    HTTPS request
 15:10:17  <span class="drop">DROP    </span> &lt;subnet&gt;.23:49303 -> &lt;subnet&gt;.47:<span class="port">22</span>          TCP    SSH connection attempt
 15:10:19  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:49306 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
 15:10:21  <span class="drop">DROP    </span> &lt;subnet&gt;.23:49304 -> &lt;subnet&gt;.47:<span class="port">3306</span>        TCP    MySQL database probe
 15:10:24  <span class="drop">DROP    </span> &lt;subnet&gt;.23:49305 -> &lt;subnet&gt;.47:<span class="port">4444</span>        TCP    Reverse shell callback
 15:10:27  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:49308 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
 15:10:29  <span class="drop">DROP    </span> &lt;subnet&gt;.23:49307 -> &lt;subnet&gt;.47:<span class="port">8080</span>        TCP    Suspicious C2 traffic</pre>

- 来自 Apex 的 HTTP（端口 80）与 HTTPS（端口 443）仍是绿色的 ALLOW，因为没有规则封禁它们
- 来自 Apex 的 SSH（22）、MySQL（3306）、反向 shell（4444）与 C2（8080）现在都是红色的 DROP

确认该模式后按 **Ctrl+C**。

> **你观察到了什么？** 基于源的规则成功封禁了来自 Apex 开发服务器的未授权流量。但请想一想：如果网络中另一台设备向 Web 服务器发送同样的 SSH 或 MySQL 流量，你的规则能拦住它吗？

??? question "为什么基于源的封禁不够充分？"
    这四条规则只匹配源地址为 Apex 开发服务器 IP 的数据包。如果网络中另一台主机（一台被攻陷的工作站、访客 Wi-Fi 上一台未受管控的设备、一位来访者的笔记本）发送完全相同的流量，每个数据包都会畅行无阻。你是在打地鼠：威胁*出现之后*才为它新增规则。你无法预判未来每一个恶意流量的来源，所以仅靠源地址封禁总会留下缺口。

---

### 阶段二：通用默认拒绝策略

在本阶段中，你将用一条通用策略替换基于源的规则，无论流量由谁发送都能保护 Web 服务器。阶段二就是背景一节中描述的主动方法。

### 步骤 5：清空阶段一的规则

在构建新策略之前，先清除阶段一的基于源规则。你要从零开始。

!!! target "删除 FORWARD 链上的所有规则"
    ```bash
    sudo iptables -F FORWARD
    ```

**这条命令的作用：** `-F` 标志会清空（删除）指定链中的所有规则。执行后，FORWARD 链为空，默认的 ACCEPT 策略重新生效，所有流量又被允许通过。

验证该链已为空：

!!! target "确认 FORWARD 链没有任何规则"
    ```bash
    sudo iptables -L FORWARD -n -v --line-numbers
    ```

输出应显示一个带 `policy ACCEPT` 的空链，与初始状态相同。

### 步骤 6：编写默认拒绝策略

现在构建通用策略。与阶段一不同，这些规则不使用 `-s` 标志，因此适用于**任何来源**的流量。

!!! target "构建白名单策略"
    ```bash
    sudo iptables -A FORWARD -p tcp --dport 80 -j ACCEPT
    sudo iptables -A FORWARD -p tcp --dport 443 -j ACCEPT
    sudo iptables -A FORWARD -j DROP
    ```

**与阶段一的差异拆解：**

| 阶段一（基于源） | 阶段二（通用） |
|---|---|
| `-s <subnet>.23 -p tcp --dport 22 -j DROP` | `-p tcp --dport 80 -j ACCEPT` |
| 只封禁来自一个 IP 的一个端口 | 允许来自任何 IP 的一个端口 |
| 需要 4 条规则，仍有缺口 | 3 条规则，覆盖完整 |
| 被动：必须先知道威胁 | 主动：自动封禁未知威胁 |

关键差异在于没有 `-s` 标志。没有它，ACCEPT 规则会匹配来自任何源的端口 80 和 443 流量；末尾的 DROP 规则则捕获其余所有流量，同样不限来源。该策略不关心流量由谁发送，只关心它是*哪一类*流量。

### 步骤 7：用监控验证通用策略

!!! target "运行监控确认新策略生效"
    ```bash
    sudo monitor
    ```

你应该看到与阶段一相同的结果：

<pre class="monitor-output"> 15:18:12  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:50211 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
 15:18:14  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:50982 -> &lt;subnet&gt;.47:<span class="port">443</span>         TCP    HTTPS request
 15:18:17  <span class="drop">DROP    </span> &lt;subnet&gt;.23:51303 -> &lt;subnet&gt;.47:<span class="port">22</span>          TCP    SSH connection attempt
 15:18:19  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:52106 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
 15:18:21  <span class="drop">DROP    </span> &lt;subnet&gt;.23:51804 -> &lt;subnet&gt;.47:<span class="port">3306</span>        TCP    MySQL database probe
 15:18:24  <span class="drop">DROP    </span> &lt;subnet&gt;.23:51505 -> &lt;subnet&gt;.47:<span class="port">4444</span>        TCP    Reverse shell callback
 15:18:27  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:52408 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
 15:18:29  <span class="drop">DROP    </span> &lt;subnet&gt;.23:51707 -> &lt;subnet&gt;.47:<span class="port">8080</span>        TCP    Suspicious C2 traffic</pre>

HTTP 与 HTTPS 为 ALLOW，其余全部为 DROP。与阶段一的差异在监控输出中看不出来，但在实践中至关重要：这条策略封禁来自*任何*来源的未授权流量，而不只是 Apex 开发服务器。

按 **Ctrl+C** 停止。

### 步骤 8：读懂规则表

!!! target "查看规则的完整详情"
    ```bash
    sudo iptables -L FORWARD -n -v --line-numbers
    ```

你的输出应类似下面这样：

```
num   pkts bytes target   prot opt in  out  source        destination
1      XX  XXXX ACCEPT   tcp  --  *   *    0.0.0.0/0     0.0.0.0/0    tcp dpt:80
2      XX  XXXX ACCEPT   tcp  --  *   *    0.0.0.0/0     0.0.0.0/0    tcp dpt:443
3      XX  XXXX DROP     all  --  *   *    0.0.0.0/0     0.0.0.0/0
```

**逐列解读：**

| 列 | 含义 | 关注点 |
|--------|---------|-----------------|
| `num` | 规则编号（在链中的位置） | 编号越小越先被评估 |
| `pkts` | 匹配到该规则的数据包数量 | 非零表示该规则正在实际匹配流量 |
| `bytes` | 匹配流量的总字节数 | 可用于估算流量规模 |
| `target` | 采取的动作（ACCEPT、DROP、REJECT） | 这就是匹配数据包的结果 |
| `prot` | 匹配的协议（tcp、udp、all） | `all` 表示任意协议 |
| `source` | 源 IP 过滤条件 | `0.0.0.0/0` 表示任意源 |
| `destination` | 目的 IP 过滤条件 | `0.0.0.0/0` 表示任意目的 |
| （最后一个字段） | 附加匹配条件 | `tcp dpt:80` 表示「TCP 目的端口 80」 |

关键观察：三条规则的 `source` 与 `destination` 列都显示 `0.0.0.0/0`。两列中相同的 `0.0.0.0/0` 证实该策略是通用的（未被源锁定）。把它与阶段一的输出对比，那时源列显示的是 Apex 开发服务器的具体 IP。

### （可选）步骤 9：体验规则顺序陷阱

步骤 9 是可选的，但强烈建议完成。你会故意以错误顺序编写规则，观察失效行为，然后修复它。通过亲身体验理解规则顺序，效果远胜于阅读文字。

!!! target "故意以错误顺序编写规则来破坏策略"
    ```bash
    sudo iptables -F FORWARD
    sudo iptables -A FORWARD -j DROP
    sudo iptables -A FORWARD -p tcp --dport 80 -j ACCEPT
    sudo iptables -A FORWARD -p tcp --dport 443 -j ACCEPT
    ```

现在列出规则：

!!! target "查看已失效的规则集"
    ```bash
    sudo iptables -L FORWARD -n -v --line-numbers
    ```

输出与正确策略看起来几乎一样，三条规则都在。但请看规则编号：

```
num   pkts bytes target   prot opt in  out  source        destination
1        0     0 DROP     all  --  *   *    0.0.0.0/0     0.0.0.0/0
2        0     0 ACCEPT   tcp  --  *   *    0.0.0.0/0     0.0.0.0/0    tcp dpt:80
3        0     0 ACCEPT   tcp  --  *   *    0.0.0.0/0     0.0.0.0/0    tcp dpt:443
```

DROP 规则是规则 1。它没有协议或端口过滤条件，因此匹配*每一个数据包*。规则 2 和 3 永远不会被执行。

运行监控查看影响：

!!! target "在监控中观察失效的策略"
    ```bash
    sudo monitor
    ```

全部为 DROP，包括 HTTP 和 HTTPS：

<pre class="monitor-output"> 15:22:12  <span class="drop">DROP    </span> &lt;subnet&gt;.23:53201 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
 15:22:14  <span class="drop">DROP    </span> &lt;subnet&gt;.23:53982 -> &lt;subnet&gt;.47:<span class="port">443</span>         TCP    HTTPS request
 15:22:17  <span class="drop">DROP    </span> &lt;subnet&gt;.23:54303 -> &lt;subnet&gt;.47:<span class="port">22</span>          TCP    SSH connection attempt
 15:22:19  <span class="drop">DROP    </span> &lt;subnet&gt;.23:55106 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
 15:22:21  <span class="drop">DROP    </span> &lt;subnet&gt;.23:54804 -> &lt;subnet&gt;.47:<span class="port">3306</span>        TCP    MySQL database probe
 15:22:24  <span class="drop">DROP    </span> &lt;subnet&gt;.23:54505 -> &lt;subnet&gt;.47:<span class="port">4444</span>        TCP    Reverse shell callback</pre>

策略已失效。防火墙封禁了所有流量，包括业务所需的合法流量。

按 **Ctrl+C**，然后修复：

!!! target "清空并以正确顺序重写规则"
    ```bash
    sudo iptables -F FORWARD
    sudo iptables -A FORWARD -p tcp --dport 80 -j ACCEPT
    sudo iptables -A FORWARD -p tcp --dport 443 -j ACCEPT
    sudo iptables -A FORWARD -j DROP
    ```

再运行一次监控确认修复：

!!! target "验证修正后的策略"
    ```bash
    sudo monitor
    ```

HTTP 与 HTTPS 重新变为 ALLOW，其余仍为 DROP：

<pre class="monitor-output"> 15:24:12  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:56201 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
 15:24:14  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:56982 -> &lt;subnet&gt;.47:<span class="port">443</span>         TCP    HTTPS request
 15:24:17  <span class="drop">DROP    </span> &lt;subnet&gt;.23:57303 -> &lt;subnet&gt;.47:<span class="port">22</span>          TCP    SSH connection attempt
 15:24:19  <span class="allow">ALLOW   </span> &lt;subnet&gt;.23:58106 -> &lt;subnet&gt;.47:<span class="port">80</span>          TCP    HTTP request
 15:24:21  <span class="drop">DROP    </span> &lt;subnet&gt;.23:57804 -> &lt;subnet&gt;.47:<span class="port">3306</span>        TCP    MySQL database probe
 15:24:24  <span class="drop">DROP    </span> &lt;subnet&gt;.23:57505 -> &lt;subnet&gt;.47:<span class="port">4444</span>        TCP    Reverse shell callback</pre>

这些规则与失效版本完全相同，只是顺序变了。

> **你学到了什么？** 同样的三条规则，因顺序不同而产生了完全不同的行为。在生产环境中，这类错误可能导致业务应用中断（如果 DROP 规则封禁了合法流量），也可能让它暴露在外（如果宽泛的 ACCEPT 规则被放在具体 DROP 规则之前）。每次修改后都要用 `--line-numbers` 列出规则，确认顺序正确。

### 步骤 10：验证并获取 Flag

!!! target "运行策略校验器"
    ```bash
    sudo check-rules
    ```

校验器会检查五项：

1. **HTTP 已允许** —— 是否存在针对 TCP 端口 80 的 ACCEPT 规则？
2. **HTTPS 已允许** —— 是否存在针对 TCP 端口 443 的 ACCEPT 规则？
3. **策略通用性** —— ACCEPT 规则是否不限定源（未锁定到某个具体 IP）？
4. **默认 DROP** —— 是否存在兜底的 DROP 规则？
5. **规则顺序** —— ACCEPT 规则是否位于 DROP 规则之前？

只要有任何一项检查未通过，校验器都会明确指出问题所在。常见的失败原因：

- 阶段一遗留的源锁定规则仍然存在（清空后不带 `-s` 重写）
- DROP 规则位于 ACCEPT 规则之上（清空后按正确顺序重写）
- 在 DROP 之前存在一条宽泛的「允许全部」规则（用 `iptables -D FORWARD -j ACCEPT` 删除它）

如果所有检查都通过，校验器会显示 Flag。在平台上提交它。

---

## 分析问题

??? question "1. 你在阶段一编写了四条基于源的 DROP 规则。阶段二策略需要多少条规则才能达到相同（或更好）的保护效果？"
    三条。两条 ACCEPT 规则（端口 80 和 443）加上一条 DROP 全部规则。默认拒绝方法不仅更简单（需要管理的规则更少），而且提供*更好*的保护，因为它封禁了每一个你未明确想到的端口。阶段一封禁了端口 22、3306、4444 和 8080。但端口 5555 呢？端口 9999 呢？端口 12345 呢？阶段二会自动封禁它们全部，因为它们不在白名单上。

??? question "2. 一位新承包商加入项目，需要针对 Web 服务器进行测试。每种方法各需要做哪些改动？"
    **阶段一（基于源）：** 你必须针对每一个可疑端口，用新承包商的 IP 地址新增四条 DROP 规则。漏掉一个端口，防御就留下缺口；完全忘了加规则，新承包商就拥有不受限制的访问。**阶段二（默认拒绝）：** 完全不需要改动。新承包商的 HTTP/HTTPS 流量已被通用 ACCEPT 规则允许，来自该承包商的所有其它流量也已被通用 DROP 规则封禁。该策略与承包商无关：它依据服务类型而非来源身份提供保护。

??? question "3. 一名员工把个人笔记本接入网络，它开始探测端口。哪种方法能拦住它？"
    只有阶段二能。阶段一的规则包含 `-s <subnet>.23`，只匹配 Apex 开发服务器的 IP。个人笔记本的 IP 地址不同，不会匹配任何 DROP 规则，其流量畅行无阻。阶段二的默认拒绝策略在 DROP 规则上没有 `-s` 标志，因此无论源 IP 是什么都会封禁所有未授权流量。这台未受管控的笔记本的 SSH 探测、MySQL 扫描以及其它所有非 HTTP/HTTPS 连接尝试都会被静默丢弃。

??? question "4. 为什么校验器会拒绝源锁定的 ACCEPT 规则？"
    像 `iptables -A FORWARD -s <subnet>.23 -p tcp --dport 80 -j ACCEPT` 这样的源锁定 ACCEPT 规则只允许*来自该特定 IP* 的 HTTP。与 DROP 全部规则结合后，这意味着来自其它所有源（包括合法用户、其它承包商和内部系统）的 HTTP 都被封禁。恰当的默认拒绝策略定义的是允许哪些*服务*，而不是允许哪些*来源*。安全性来自限制*哪一类流量*通过，而不是*谁*发送它。端口过滤是守门人，源过滤则是用于特定场景的辅助工具。

??? question "5. 在生产环境中，你可能还会为这条策略添加哪些规则？"
    常见的补充包括：DNS（TCP/UDP 端口 53），让 Web 服务器能解析主机名；NTP（UDP 端口 123）用于时间同步，这对 TLS 证书与日志记录至关重要；ICMP（ping）用于网络监控与排障；以及可能来自某个特定管理网段的 SSH（端口 22），用于管理。每一项补充都应有书面记录的业务需求作为依据。原则不变：从全部拒绝开始，只添加必需的内容。你添加的每条规则都是潜在的攻击面，因此每条都应是深思熟虑的决定，而不是图方便。

---

## 记录你的发现

> **阶段一规则（基于源，粘贴 `iptables -L FORWARD -n -v --line-numbers` 的输出）：**
>
> ```
> (paste here)
> ```
>
> **阶段一需要多少条规则？** ______
>
> **阶段二规则（通用策略，粘贴 `iptables -L FORWARD -n -v --line-numbers` 的输出）：**
>
> ```
> (paste here)
> ```
>
> **阶段二需要多少条规则？** ______
>
> **哪种方法提供更好的保护？为什么？**
>
>
>
> **当你把 DROP 放在 ACCEPT 之前时发生了什么？（步骤 9）**
>
>
>
> **如何提交：** 在练习页面上按你恢复出的原样输入 Flag，保留 `OCR{...}` 外层格式。
>
> **Flag:** `OCR{________________________________}`
