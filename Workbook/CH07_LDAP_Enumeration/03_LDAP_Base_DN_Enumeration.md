# 练习 7.3：LDAP 基准 DN 枚举

## 开始之前

在练习 7.2 中，你确认了 FinanceCorp 的 LDAP 服务器接受匿名绑定。你使用的基准 DN 是 `dc=financecorp,dc=local`，因为实验说明直接告诉了你它是什么。在真实的渗透测试中，你不会事先知道基准 DN；你需要自己去发现它。root DSE 就是让这种发现成为可能的机制。

## 场景

你正在继续 FinanceCorp 的项目。你已确认针对目标的匿名 LDAP 查询可以正常工作。不过，你的团队负责人指出，在真实评估中你不能假定自己知道域名或目录结构。你需要证明自己能够通过查询 root DSE 从零开始发现基准 DN。一旦拿到基准 DN，后续每一次查询都会以它作为搜索目录树的起点。

## 你的目标

- 查询 root DSE 以发现服务器的命名上下文
- 从 `namingContexts` 属性中识别基准 DN
- 理解 LDAP 目录树的层级结构
- 使用发现的基准 DN 执行有针对性的目录搜索
- 取得嵌入在目录数据中的 Flag

---

## 背景：root DSE 与基准 DN

每台 LDAP 服务器都会公开一个称为 **root DSE** 的特殊条目（DSA-Specific Entry，其中 DSA 指目录系统代理）。root DSE 位于目录的最顶端，在所有其他条目之上；它描述的是服务器本身，而不是任何目录内容。它始终可访问，即使服务器限制了对目录其余部分的匿名访问。

root DSE 包含若干重要属性。对枚举而言最关键的是 `namingContexts`，它列出服务器托管的每一个基准 DN。基准 DN 是目录分区的根；即所有其他条目都从它向下延伸的最顶层条目。对于 FinanceCorp 的域 `financecorp.local`，基准 DN 是 `dc=financecorp,dc=local`。

理解域名如何映射到基准 DN 并不复杂。域名中每个以点分隔的部分都成为 DN 中的一个 `dc=`（域组件）元素，它们之间用逗号连接：

```
financecorp.local  →  dc=financecorp,dc=local
corp.example.com   →  dc=corp,dc=example,dc=com
```

基准 DN 之下的目录树被组织成**组织单位（OU）**。OU 是把相关对象分组存放的容器；很像文件系统中的文件夹。FinanceCorp 的目录包含用于 Users、Groups 和 ServiceAccounts 的 OU。

```mermaid
graph TD
    A["dc=financecorp,dc=local<br/>(基准 DN)"] --> B["ou=Users"]
    A --> C["ou=Groups"]
    A --> D["ou=ServiceAccounts"]
    B --> E["uid=jmitchell"]
    B --> F["uid=schen"]
    C --> G["cn=admins"]
    D --> H["uid=svc-backup"]

    style A fill:#4a90d9,color:#fff
    style B fill:#d9a34a,color:#fff
    style C fill:#d9a34a,color:#fff
    style D fill:#d9a34a,color:#fff
```

## 工具入门：查询 root DSE

查询 root DSE 需要使用一组特定的 ldapsearch 标志组合，与常规目录搜索不同。你把基准 DN 设为空字符串，并把搜索范围设为 `base`，这告诉服务器你想要的是 root DSE 本身，而不是它下面的任何目录条目。

!!! kali "root DSE 查询语法"
    把 `<target_ip>` 替换为活动实验视图中的目标 IP。下面的命令请求 root DSE，其后的标志表格解释了每个部分。

    ```bash
    ldapsearch -x -H ldap://<target_ip> -b "" -s base "(objectclass=*)"
    ```

    root DSE 查询所用的标志各有特定用途：

    | 标志 | 用途 |
    |------|---------|
    | `-x` | 使用简单认证（匿名绑定需要） |
    | `-H ldap://<target_ip>` | 目标 LDAP 服务器 URI |
    | `-b ""` | 空基准 DN；告诉服务器返回 root DSE |
    | `-s base` | 搜索范围设为“base”；只返回基准 DN 本身的条目，不返回其子条目 |
    | `"(objectclass=*)"` | 匹配任意对象类；这是一个匹配所有内容的通配符过滤器 |

**root DSE 输出示例：**

```
# extended LDIF
#
# LDAPv3
# base <> with scope baseObject
# filter: (objectclass=*)
# requesting: ALL
#

#
dn:
objectClass: top
supportedLDAPVersion: 3
namingContexts: dc=financecorp,dc=local
subschemaSubentry: cn=Subschema
```

`namingContexts` 那一行显示了基准 DN：`dc=financecorp,dc=local`。在真实的 Active Directory 服务器上，你可能会看到多个命名上下文，包括域分区、配置分区和架构分区。

---

## 操作步骤

### 第 1 步：启动练习

在浏览器中打开平台并启动练习环境。

- 导航到 **练习** → **LDAP 枚举** → **Level 1**
- 在“LDAP 基准 DN 枚举”上点击**启动**
- 等待状态变为**运行中**
- 记下活动实验视图中显示的**目标 IP**

### 第 2 步：查询 root DSE

!!! kali "查询 root DSE"
    运行 root DSE 查询，发现服务器的命名上下文：

    ```bash
    ldapsearch -x -H ldap://<target_ip> -b "" -s base "(objectclass=*)"
    ```

    空的 `-b ""` 与 `-s base` 组合是请求 root DSE 的标准方式。在输出中寻找 `namingContexts` 属性；它包含你后续所有查询都需要的基准 DN。

### 第 3 步：记录基准 DN

从 root DSE 输出中找出 `namingContexts` 的值。在 FinanceCorp 实验中，你应当看到：

```
namingContexts: dc=financecorp,dc=local
```

记下这个基准 DN。从现在起，你会把它作为每一次 ldapsearch 查询的 `-b` 参数使用。

### 第 4 步：用目录搜索验证基准 DN

!!! kali "用目录搜索验证基准 DN"
    现在用你发现的基准 DN 执行一次目录搜索。把结果限制为组织单位，以便查看目录的顶层结构：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "dc=financecorp,dc=local" \
      "(objectClass=organizationalUnit)"
    ```

    过滤器 `(objectClass=organizationalUnit)` 把结果限制为仅 OU 条目。你应当看到目录中的主要容器：Users、Groups 和 ServiceAccounts。

### 第 5 步：转储整棵子树以找到 Flag

!!! kali "转储整棵子树"
    只按 OU 过滤时你只能看到容器，但 Flag 位于其中一个容器内部的条目上。从基准 DN 执行一次全子树搜索，返回每一个条目，包括携带 Flag 的服务账户：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "dc=financecorp,dc=local" \
      "(objectClass=*)"
    ```

    过滤器 `(objectClass=*)` 匹配基准 DN 之下的每一个条目。浏览输出并阅读每个 `description` 属性。Flag 以 `OCR{...}` 格式出现在 `ou=ServiceAccounts` 下 `svc-backup` 条目上。要直接跳到它，可以把输出通过管道传给 grep：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "dc=financecorp,dc=local" \
      "(objectClass=*)" | grep "OCR{"
    ```

### 第 6 步：理解 DN 的组成部分

回顾搜索返回的各个 DN，并把它们拆解成组成部分。每个 DN 都告诉你某个对象在目录层级中所处的位置：

| DN | 含义 |
|----|---------|
| `dc=financecorp,dc=local` | 域根 |
| `ou=Users,dc=financecorp,dc=local` | 域根下的 Users 容器 |
| `ou=Groups,dc=financecorp,dc=local` | 域根下的 Groups 容器 |
| `ou=ServiceAccounts,dc=financecorp,dc=local` | 域根下的 ServiceAccounts 容器 |

识别这些模式，你就能预测特定类型的对象存放在哪里，从而编写有针对性的搜索查询。

---

### 记录你的发现

> **root DSE 查询输出：**
>
> ```
> (paste your Root DSE output here)
> ```
>
> **发现的基准 DN：** ___________________________
>
> **支持的 LDAP 版本：** ___________________________
>
> **找到的组织单位：**
>
> | OU 名称 | 完整 DN |
> |---------|---------|
> |         |         |
> |         |         |
> |         |         |
>
> **提交方式：** 在练习页面上按你恢复出的原样输入 Flag，保留 `OCR{...}` 外层包装。
>
> **Flag：** ___________________________

---

### 第 7 步：记录 Flag

Flag 以 `OCR{<flag_here>}` 格式出现在全子树搜索返回的目录数据中。复制它，粘贴到平台的**提交 Flag**表单中，然后点击**提交**。

---

## 分析问题

**1. 为什么 root DSE 查询使用空的基准 DN 和 base 范围？**

??? note "显示答案"

    root DSE 不属于常规目录树；它存在于所有命名上下文之上。用空的基准 DN（`-b ""`）查询，是告诉服务器你想要服务器自身的元数据条目，而不是任何目录内容。base 范围（`-s base`）确保只返回 root DSE 条目本身，而不返回它下面的条目。这些参数共同构成一条每台 LDAP 服务器都能识别的特殊查询。

**2. 真实的 Active Directory 服务器可能显示多个 namingContexts。它们分别代表什么？**

??? note "显示答案"

    Active Directory 使用多个目录分区。域分区（例如 `dc=corp,dc=example,dc=com`）存放用户、组和计算机对象。配置分区（`cn=Configuration,dc=corp,dc=example,dc=com`）存放站点拓扑和服务配置。架构分区（`cn=Schema,cn=Configuration,...`）定义属性类型和对象类。每个分区都作为 root DSE 中一个独立的 namingContext 出现。

**3. 知道基准 DN 如何帮助攻击者规划后续枚举？**

??? note "显示答案"

    基准 DN 是所有 LDAP 查询必需的起点。没有它，攻击者就无法构造针对该目录的有效搜索请求。知道基准 DN 还会暴露域名（financecorp.local），这对 Kerberos 攻击、DNS 枚举和制作钓鱼邮件都很有用。基准 DN 是后续每一步枚举赖以建立的基础。

---

## 关键要点

- root DSE 是一个描述服务器本身的特殊 LDAP 条目，无需认证即可访问
- 使用 `-b "" -s base` 查询，获取的是 root DSE 而不是常规目录条目
- root DSE 中的 `namingContexts` 属性揭示了基准 DN
- 域名直接映射为基准 DN：`financecorp.local` 变成 `dc=financecorp,dc=local`
- OU 把目录组织成逻辑容器，例如 Users、Groups 和 ServiceAccounts
- 使用 `(objectClass=*)` 的全子树搜索会返回每一个条目，这正是获取只按 OU 过滤时看不到的数据的方式
- 既然你已经知道基准 DN 和目录结构，下一个练习将瞄准存放在 `ou=Users` 下的用户账户
