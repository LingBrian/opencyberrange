# 练习 7.4：LDAP 用户枚举

## 开始之前

在练习 7.3 中，你发现了基准 DN，并看到了 FinanceCorp 目录的组织结构。你知道用户账户位于 `ou=Users,dc=financecorp,dc=local` 之下。现在你将直接查询该容器，并提取每个用户账户及其属性；包括姓名、电子邮件地址、用户 ID 和主目录。

## 场景

你正在深入 FinanceCorp 的 LDAP 评估。团队负责人想要一份完整的目录用户账户清单。用户名是 LDAP 枚举中最有价值的产出，因为它们直接服务于凭据攻击。你提取的每个用户名，之后都可以用来测试口令策略、喷洒常见口令，或发起定向网络钓鱼。你的任务是枚举所有用户并记录他们的属性。

## 你的目标

- 查询 LDAP 目录中的所有用户账户条目
- 使用 LDAP 搜索过滤器定位特定的对象类
- 提取关键用户属性：uid、cn、sn、mail、uidNumber、homeDirectory
- 理解 LDAP 搜索过滤器的工作方式
- 取得嵌入在目录数据中的 Flag

---

## 背景：LDAP 搜索过滤器与用户对象

LDAP 搜索过滤器控制服务器返回哪些条目。过滤器是一个用括号括起来的字符串，它规定了条目必须满足的条件。每个 LDAP 查询都包含一个过滤器，即使它只是匹配所有内容的通配符 `(objectclass=*)`。

过滤器遵循前缀表示法语法。运算符在前，其后是属性名和值。以下是需要你理解的过滤器类型：

| 过滤器类型 | 语法 | 示例 | 含义 |
|------------|--------|---------|---------|
| 相等 | `(attribute=value)` | `(uid=jmitchell)` | uid 等于“jmitchell” |
| 存在 | `(attribute=*)` | `(mail=*)` | 条目具有 mail 属性 |
| 通配符 | `(attribute=val*)` | `(cn=J*)` | cn 以“J”开头 |
| 与（AND） | `(&(filter1)(filter2))` | `(&(objectClass=inetOrgPerson)(uid=jmitchell))` | 两个条件都必须为真 |
| 或（OR） | `(|(filter1)(filter2))` | `(|(uid=jmitchell)(uid=schen))` | 任一条件为真即可 |
| 非（NOT） | `(!(filter))` | `(!(uid=svc-backup))` | uid 不是“svc-backup” |

OpenLDAP 目录中的用户账户通常使用两种对象类之一。`inetOrgPerson` 类表示标准组织用户，包含 `uid`、`cn`（通用名）、`sn`（姓氏）、`mail` 和 `telephoneNumber` 等属性。`posixAccount` 类增加了 Unix 特有的属性，例如 `uidNumber`、`gidNumber`、`homeDirectory` 和 `loginShell`。许多条目会同时使用这两个类。

每个用户条目上存储的属性，都能勾勒出此人及其角色的详细画像。以下是关键属性告诉你的信息：

| 属性 | 含义 | 对攻击者的价值 |
|-----------|---------|---------------|
| `uid` | 用户名 / 登录 ID | 凭据攻击的首要目标 |
| `cn` | 全名（通用名） | 可用于社会工程和网络钓鱼 |
| `sn` | 姓氏（Surname） | 有助于识别具体个人 |
| `mail` | 电子邮件地址 | 网络钓鱼目标，也可能用作登录 ID |
| `uidNumber` | Unix 数字用户 ID | 可识别特权账户（UID 较小） |
| `gidNumber` | 主组 ID 号 | 揭示组成员关系 |
| `homeDirectory` | 用户主目录路径 | 揭示命名约定和系统路径 |

---

## 工具入门：带过滤器和属性选择的 ldapsearch

你已经从练习 7.2 中掌握了 ldapsearch 的基本语法。在本练习中，你将新增两项能力：搜索过滤器和属性选择。

!!! kali "用户枚举语法"
    把 `<target_ip>` 替换为活动实验视图中显示的目标 IP。第一条命令列出 Users OU 中的每个用户账户。

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Users,dc=financecorp,dc=local" \
      "(objectClass=inetOrgPerson)"
    ```

    为了把输出裁剪到只剩你关心的字段，可以附加一个属性列表。下一条命令只返回 uid、cn 和 mail 属性。

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Users,dc=financecorp,dc=local" \
      "(objectClass=inetOrgPerson)" \
      uid cn mail
    ```

    这些命令中的新元素各有特定用途：

    | 元素 | 用途 |
    |---------|---------|
    | `-b "ou=Users,dc=financecorp,dc=local"` | 把搜索范围缩小到仅 Users OU，而不是整个目录 |
    | `"(objectClass=inetOrgPerson)"` | 过滤器；只返回属于用户账户的条目 |
    | `uid cn mail` | 属性列表；只返回这些特定属性，而不是全部属性 |

**示例输出：**

```
# jmitchell, Users, financecorp.local
dn: uid=jmitchell,ou=Users,dc=financecorp,dc=local
objectClass: inetOrgPerson
objectClass: posixAccount
uid: jmitchell
cn: James Mitchell
sn: Mitchell
mail: jmitchell@financecorp.local
uidNumber: 1001
gidNumber: 1000
homeDirectory: /home/jmitchell
```

每个条目块都以一行注释开头，显示该条目的位置；其后是 DN，然后是所有匹配的属性。

---

## 操作步骤

### 第 1 步：启动练习

在浏览器中打开平台并启动练习环境。

- 导航到 **练习** → **LDAP 枚举** → **Level 1**
- 在“LDAP 用户枚举”上点击**启动**
- 等待状态变为**运行中**
- 记下活动实验视图中显示的**目标 IP**

### 第 2 步：枚举所有用户

!!! kali "枚举所有用户"
    针对 Users OU 中的用户账户运行 ldapsearch 查询：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Users,dc=financecorp,dc=local" \
      "(objectClass=inetOrgPerson)"
    ```

    过滤器 `(objectClass=inetOrgPerson)` 匹配标准用户账户条目。基准 DN 设为 `ou=Users`，以便只搜索存放用户的容器。查看输出，记下返回了多少个用户条目。

### 第 3 步：提取特定属性

!!! kali "提取特定属性"
    完整输出包含每个用户条目上的所有属性，可能会让人不堪重负。把结果缩小到渗透测试真正关心的属性：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Users,dc=financecorp,dc=local" \
      "(objectClass=inetOrgPerson)" \
      uid cn mail
    ```

    在命令末尾加上 `uid cn mail`，告诉 ldapsearch 只返回这三个属性。输出会变得干净得多，也更容易解析。

### 第 4 步：尝试其他过滤器

!!! kali "尝试其他过滤器"
    有些 LDAP 目录使用 `posixAccount` 而不是 `inetOrgPerson` 作为用户条目。用不同的过滤器运行同样的查询，看看是否会出现额外的账户：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Users,dc=financecorp,dc=local" \
      "(objectClass=posixAccount)" uid cn
    ```

    对比两次查询的结果。在 FinanceCorp 实验中，应当出现相同的用户，因为每个条目都同时使用这两个对象类。

### 第 5 步：搜索特定用户

!!! kali "搜索特定用户"
    通过按 uid 搜索单个用户，演示有针对性的枚举：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Users,dc=financecorp,dc=local" \
      "(uid=jmitchell)"
    ```

    相等过滤器 `(uid=jmitchell)` 只返回 uid 属性匹配“jmitchell”的条目。把 `jmitchell` 替换为你在第 2 步中找到的任意用户名，就能取得该账户的完整记录。

### 第 6 步：构建用户名列表

!!! kali "构建用户名列表"
    把 ldapsearch 与有针对性的属性请求结合起来，生成一份干净的用户名列表：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Users,dc=financecorp,dc=local" \
      "(objectClass=inetOrgPerson)" uid | grep "^uid:"
    ```

    `grep "^uid:"` 会过滤输出，只显示以 `uid:` 开头的行，从而得到目录中每个用户名的干净列表。在真实的评估中，你会把这份列表保存到文件，用于后续的凭据攻击。

### 第 7 步：在 ServiceAccounts OU 中查找 Flag

!!! kali "在整个目录中搜索 Flag"
    Users OU 存放标准员工账户，但 FinanceCorp 把服务账户放在另一个名为 `ou=ServiceAccounts` 的 OU 中。Flag 位于 `svc-backup` 服务账户的 `description` 属性中，因此限定在 `ou=Users` 范围内的搜索无法触及它。从基准 DN 执行一次全子树搜索，并读取每个条目：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "dc=financecorp,dc=local" \
      "(objectClass=*)"
    ```

    要直接跳到 Flag，可以把输出通过管道传给 grep：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "dc=financecorp,dc=local" \
      "(objectClass=*)" | grep "OCR{"
    ```

    Flag 以 `OCR{...}` 格式出现在 `uid=svc-backup,ou=ServiceAccounts,dc=financecorp,dc=local` 条目上。

---

### 记录你的发现

> **找到的用户账户总数：** ___________________________
>
> **用户账户摘要：**
>
> | uid | cn（全名） | mail |
> |-----|---------------|------|
> |     |               |      |
> |     |               |      |
> |     |               |      |
> |     |               |      |
> |     |               |      |
>
> **是否存在 uidNumber 较低（可能是特权账户）的账户？** ___________________________
>
> **提交方式：** 在练习页面上按你恢复出的原样输入 Flag，保留 `OCR{...}` 外层包装。
>
> **Flag：** ___________________________

---

### 第 8 步：记录 Flag

Flag 以 `OCR{<flag_here>}` 格式出现在服务账户条目中。复制它，粘贴到平台的**提交 Flag**表单中，然后点击**提交**。

---

## 分析问题

**1. 为什么用户枚举被认为是 LDAP 中最有价值的发现？**

??? note "显示答案"

    用户名是凭据拼图的前一半。拿到完整有效的用户名清单后，攻击者可以执行口令喷洒（用同一个常见口令尝试每个账户）、定向暴力破解，或用泄露数据库中的口令进行撞库。没有有效用户名时，攻击者必须同时猜测用户名和口令，难度呈指数级上升。

**2. 使用 `(objectClass=inetOrgPerson)` 查询与使用 `(objectClass=posixAccount)` 查询有什么区别？**

??? note "显示答案"

    `inetOrgPerson` 类是在 RFC 2798 中定义的通用用户对象类，包含 uid、cn、sn 和 mail 等属性。`posixAccount` 类增加了 Unix/Linux 特有的属性，例如 uidNumber、gidNumber、homeDirectory 和 loginShell。许多 LDAP 条目同时属于这两个类。用任一过滤器查询可能返回相同的用户，但可用属性会因条目所属的类而不同。

**3. 攻击者在后续攻击阶段可以如何利用 homeDirectory 属性？**

??? note "显示答案"

    homeDirectory 属性揭示了服务器上的文件系统路径结构（例如 `/home/jmitchell`）。知道命名约定有助于攻击者推断其他用户的路径、定位潜在的 SSH 密钥文件（`/home/jmitchell/.ssh/`）、识别网络挂载的主目录，并了解服务器的操作系统和目录布局。路径模式还能揭示用户账户是本地账户还是集中管理。

**4. 你用 `grep` 提取了干净的用户名列表。为什么生成用户名列表文件很重要？**

??? note "显示答案"

    干净的用户名列表可以直接输入自动化工具。Hydra、Medusa 和 CrackMapExec 等口令喷洒工具都接受用户名列表文件作为输入。拥有一份经过验证的真实用户名列表，可以消除猜测，使凭据攻击高效得多。这份列表对基于电子邮件的攻击、社会工程和梳理组织层级同样有价值。

---

## 关键要点

- 诸如 `(objectClass=inetOrgPerson)` 之类的 LDAP 搜索过滤器让你能定位特定类型的目录条目
- 用户账户包含有价值的属性：uid、cn、sn、mail、uidNumber、homeDirectory
- 把基准 DN 设为 `ou=Users` 可将搜索聚焦于用户账户，但限定范围的搜索会漏掉存放在其他 OU（例如 `ou=ServiceAccounts`）中的条目
- 在 ldapsearch 命令后附加属性名可以限制返回哪些字段
- 从 LDAP 提取的干净用户名列表是后续章节中凭据攻击的基础
- 既然你已经拿到用户账户，下一个练习将枚举安全组，以弄清哪些人拥有特权访问
