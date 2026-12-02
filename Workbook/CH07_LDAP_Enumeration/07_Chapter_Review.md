# 第 7 章：回顾

## 你学到了什么

在六个实验中，你学会了从零开始枚举 LDAP 目录。你首先用 Nmap 检测服务，然后测试服务器是否接受匿名（未经认证的）查询。你通过查询 root DSE 发现了基准 DN，从 People OU 中提取了每个用户账户，从 Groups OU 映射了安全组成员关系，最后把所有技术组合成一次彻底的枚举。你收集到的用户名和组成员关系构成了下一章凭据攻击的基础。

## 你走过的进阶路径

每个实验都为你的 LDAP 枚举能力增加了一层：

```mermaid
graph LR
    A["7.1 检测"] --> B["7.2 匿名绑定"]
    B --> C["7.3 基准 DN"]
    C --> D["7.4 用户"]
    D --> E["7.5 组"]
    E --> F["7.6 综合枚举"]

    style A fill:#4a90d9,color:#fff
    style F fill:#6aaa64,color:#fff
```

| 练习 | 你新增的能力 | 为何重要 |
|-----|---------------|----------------|
| 7.1 | LDAP 服务检测 | 确认 389 端口开放，并将软件识别为 OpenLDAP slapd |
| 7.2 | 匿名绑定测试 | 证明服务器接受未经认证的查询；这是一项严重的配置错误 |
| 7.3 | 基准 DN 发现 | 找到目录树的根，使后续所有查询成为可能 |
| 7.4 | 用户枚举 | 从目录中提取每个用户名、电子邮件地址和用户属性 |
| 7.5 | 组枚举 | 映射安全组，并识别出 Domain Admin 成员 |
| 7.6 | 综合枚举 | 把所有技术组合成一套可重复的方法 |

---

## 自我评估

在不回看操作步骤的情况下回答以下问题。如果某道题让你卡住，说明该主题在继续之前值得重新温习。

**1.** LDAP 默认运行在哪个端口，LDAPS 使用哪个端口？

> &nbsp;
>
> &nbsp;

**2.** 哪条 ldapsearch 命令可以测试匿名绑定访问？

> &nbsp;
>
> &nbsp;

**3.** 如何查询 root DSE 来发现基准 DN？

> &nbsp;
>
> &nbsp;

**4.** ldapsearch 中的 `-x` 标志有什么作用？

> &nbsp;
>
> &nbsp;

**5.** 哪个 LDAP 过滤器匹配所有 inetOrgPerson 类的用户账户？

> &nbsp;
>
> &nbsp;

**6.** `memberUid` 和 `member` 这两个组属性有什么区别？

> &nbsp;
>
> &nbsp;

**7.** 为什么 Domain Admins 组是 LDAP 枚举中优先级最高的目标？

> &nbsp;
>
> &nbsp;

**8.** 哪个 Nmap 脚本可以从 LDAP 服务器获取 root DSE？

> &nbsp;
>
> &nbsp;

---

## 命令速查表

请把下面的参考放在手边，供本书余下部分随时查阅。

| 命令 | 作用 |
|---------|-------------|
| `nmap -p 389 -sV <target>` | 检测 LDAP 服务及版本 |
| `nmap -p 389 --script=ldap-rootdse <target>` | 通过 Nmap 提取 root DSE |
| `nmap -p 389 --script=ldap-search <target>` | 通过 Nmap 执行自动化 LDAP 搜索 |
| `ldapsearch -x -H ldap://<target> -b "" -s base "(objectclass=*)"` | 查询 root DSE 以获取基准 DN |
| `ldapsearch -x -H ldap://<target> -b "<base_dn>"` | 匿名绑定测试 / 完整转储 |
| `ldapsearch -x -H ldap://<target> -b "<base_dn>" "(objectClass=organizationalUnit)"` | 列出所有组织单位 |
| `ldapsearch -x -H ldap://<target> -b "ou=Users,<base_dn>" "(objectClass=inetOrgPerson)"` | 枚举所有用户账户 |
| `ldapsearch -x -H ldap://<target> -b "ou=Users,<base_dn>" "(objectClass=inetOrgPerson)" uid cn mail` | 仅返回指定属性的用户 |
| `ldapsearch -x -H ldap://<target> -b "ou=Groups,<base_dn>" "(objectClass=posixGroup)"` | 枚举所有 POSIX 组 |
| `ldapsearch -x -H ldap://<target> -b "ou=Groups,<base_dn>" "(objectClass=groupOfNames)"` | 枚举 groupOfNames 组 |
| `ldapsearch -x -H ldap://<target> -b "<base_dn>" "(cn=Domain Admins)"` | 按名称查询特定组 |
| `ldapsearch -x -H ldap://<target> -b "<base_dn>" "(uid=jmitchell)"` | 按 uid 查询特定用户 |
| `ldapsearch -x -H ldap://<target> -b "<base_dn>" "(objectClass=*)" \| grep "OCR{"` | 全子树转储，可从服务账户中揭示 Flag |

---

## 关键概念参考

以下术语贯穿本章。请复习任何你还不完全熟悉的条目。

| 术语 | 定义 |
|------|-----------|
| LDAP | 轻量级目录访问协议；一种用于查询目录服务的协议 |
| slapd | 独立 LDAP 守护进程；OpenLDAP 服务器进程 |
| DN | 可分辨名称；标识目录树中某个条目的唯一路径 |
| 基准 DN | 目录分区的根条目（例如 `dc=financecorp,dc=local`） |
| root DSE | 顶层服务器元数据条目，公布服务能力和命名上下文 |
| 匿名绑定 | 不携带任何凭据建立的 LDAP 连接 |
| OU | 组织单位；把相关目录条目分组的容器 |
| LDIF | LDAP 数据交换格式；LDAP 数据的标准文本格式 |
| `dc` | 域组件；表示域名一部分的 DN 元素 |
| `cn` | 通用名；表示对象名称的 DN 元素 |
| `ou` | 组织单位；表示容器的 DN 元素 |
| `inetOrgPerson` | 用于标准用户账户的对象类 |
| `posixAccount` | 为用户条目增加 Unix 特有属性的对象类 |
| `posixGroup` | 以简单用户名（memberUid）存储成员的组对象类 |
| `groupOfNames` | 以完整可分辨名称存储成员的组对象类 |
| NSE | Nmap 脚本引擎；在 Nmap 扫描期间运行脚本的框架 |

---

## 前后衔接：接下来是什么

你现在已经掌握了 FinanceCorp 目录的完整画面；每个用户名、每个电子邮件地址、每条组成员关系，以及每个特权账户。但仅有目录数据并不能让你进入系统。要从枚举走向访问，你需要凭据。

第 8 章会把你在这里提取的用户名用于测试口令。你将先用手工方式、借助已知默认口令测试凭据，然后进阶到口令喷洒和暴力破解等自动化技术。你在练习 7.5 中识别出的 Domain Admin 账户将成为主要目标。只要对其中一个账户成功登录一次，你就能完全控制该域。

整个进阶过程大致如下：LDAP 给了你“谁”，第 8 章则找出“怎么进”。

---

## 自我评估答案

**1.** LDAP 运行在 389 端口（未加密）。LDAPS 运行在 636 端口（使用 TLS 加密）。

**2.** `ldapsearch -x -H ldap://<target> -b "dc=financecorp,dc=local"`：`-x` 标志使用简单认证，并且不提供 `-D` 或 `-w` 标志即构成匿名绑定。

**3.** `ldapsearch -x -H ldap://<target> -b "" -s base "(objectclass=*)"`：空的基准 DN 和 base 范围告诉服务器返回 root DSE，其中包含 `namingContexts` 属性。

**4.** `-x` 标志选择简单认证而不是 SASL。匿名绑定和明文凭据绑定都需要简单认证。没有 `-x` 时，ldapsearch 默认使用 SASL，这需要额外配置。

**5.** `(objectClass=inetOrgPerson)`：一个相等过滤器，匹配 objectClass 属性中包含 inetOrgPerson 的任何条目。

**6.** `memberUid` 属性（由 posixGroup 使用）存储诸如 `jmitchell` 这样的简单用户名字符串。`member` 属性（由 groupOfNames 使用）存储完整的可分辨名称，例如 `uid=jmitchell,ou=Users,dc=financecorp,dc=local`。不同的组对象类使用不同的成员关系格式。

**7.** Domain Admins 对整个域拥有不受限制的控制权。攻陷一个 Domain Admin 账户，就能创建账户、修改访问权限、提取所有用户的凭据，并访问任何资源。识别这些账户，能让攻击者把凭据攻击集中在价值最高的目标上。

**8.** `ldap-rootdse` Nmap 脚本会查询 root DSE，并返回服务器的 namingContexts、支持的 LDAP 版本以及其他元数据。用 `nmap -p 389 --script=ldap-rootdse <target>` 运行它。
