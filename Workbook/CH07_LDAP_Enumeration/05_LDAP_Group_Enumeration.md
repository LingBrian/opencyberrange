# 练习 7.5：LDAP 组枚举

## 开始之前

在练习 7.4 中，你从 FinanceCorp 目录中提取了完整的用户账户列表。知道谁拥有账户很有价值，但知道他们属于哪些组则更有威力。组成员关系决定了每个用户能访问什么；而识别“Domain Admins”这类特权组的成员，会直接告诉你凭据攻击应当瞄准哪些账户。

## 场景

你正在继续 FinanceCorp 的评估。你的团队现在掌握了来自 LDAP 目录的完整用户名列表。团队负责人希望你把组织的组结构梳理出来，尤其是任何授予提升权限的组。理解组成员关系有助于确定先攻击哪些账户的优先级。只要攻陷一个 Domain Admin 账户，攻击者就能控制整个域。

## 你的目标

- 查询 LDAP 目录中的所有组条目
- 识别目录中的关键安全组：admins、developers 和 finance
- 提取组成员关系属性，以确定每个组包含哪些用户
- 理解 LDAP 中用户与组之间的关系
- 取得嵌入在目录数据中的 Flag

---

## 背景：LDAP 组与成员关系

LDAP 目录通过组来组织访问控制。组条目包含其成员列表，而这些成员关系决定了每个用户能访问哪些资源。在企业环境中，组通常对应部门（Finance、HR、Engineering）和权限级别（Domain Admins、IT Staff、Help Desk）。

OpenLDAP 目录中存在两种常见的组对象类。`posixGroup` 类使用 `memberUid` 属性存储成员关系，该属性包含简单的用户名字符串。`groupOfNames` 类使用 `member` 属性存储成员关系，该属性包含成员条目的完整可分辨名称。有些目录会同时使用这两个类，具体取决于它们的配置方式。

以下是每种成员关系模型在实际中的样子：

**posixGroup 示例（memberUid；简单用户名）：**

```
dn: cn=developers,ou=Groups,dc=financecorp,dc=local
objectClass: posixGroup
cn: developers
gidNumber: 1001
memberUid: schen
memberUid: developer1
```

**groupOfNames 示例（member；完整 DN）：**

```
dn: cn=Domain Admins,ou=Groups,dc=financecorp,dc=local
objectClass: groupOfNames
cn: Domain Admins
member: uid=jmitchell,ou=Users,dc=financecorp,dc=local
member: uid=schen,ou=Users,dc=financecorp,dc=local
```

两者的区别很重要，因为你查询的属性取决于对象类。如果组使用 `member` 存储成员，那么查询 `memberUid` 将一无所获，反之亦然。

从渗透测试的角度看，某些组需要立即关注。FinanceCorp 目录定义了三个组，每个都对应一个在攻击中应当权衡的权限层级：

| 组名称 | 为何重要 |
|-----------|---------------|
| admins | 对环境的行政管理控制权；价值最高的目标 |
| developers | 很可能对应用服务器和源代码拥有提升的访问权限 |
| finance | 可访问财务数据；在数据外泄场景中价值很高 |

```mermaid
graph TD
    A["ou=Groups"] --> B["cn=admins"]
    A --> C["cn=developers"]
    A --> D["cn=finance"]
    B --> F["jmitchell"]
    C --> G["schen"]
    C --> H["developer1"]
    D --> I["accountant1"]

    style A fill:#4a90d9,color:#fff
    style B fill:#d94a4a,color:#fff
```

## 工具入门：用 ldapsearch 查询组

组枚举使用你在本章中一直在构建的同一套 ldapsearch 语法。关键区别在于搜索过滤器和基准 DN。

!!! kali "组枚举语法"
    把 `<target_ip>` 替换为活动实验视图中显示的目标 IP。第一条命令列出 Groups OU 中的每个 POSIX 组。

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Groups,dc=financecorp,dc=local" \
      "(objectClass=posixGroup)"
    ```

    有些目录把组存储为 `groupOfNames`。下一条命令针对该对象类。

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Groups,dc=financecorp,dc=local" \
      "(objectClass=groupOfNames)"
    ```

    要详细检查某个组，可以按其通用名过滤。下面的命令会取出 admins 组，该组包含本目录中权限最高的账户。

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Groups,dc=financecorp,dc=local" \
      "(cn=admins)"
    ```

    相关标志和过滤器汇总如下：

    | 元素 | 用途 |
    |---------|---------|
    | `-b "ou=Groups,dc=financecorp,dc=local"` | 仅在 Groups OU 内搜索 |
    | `"(objectClass=posixGroup)"` | 匹配属于 POSIX 组的条目 |
    | `"(objectClass=groupOfNames)"` | 匹配属于 groupOfNames 组的条目 |
    | `"(cn=admins)"` | 只匹配名为“admins”的组 |
    | `cn memberUid member gidNumber` | 可选属性列表，用于限制返回的字段 |

---

## 操作步骤

### 第 1 步：启动练习

在浏览器中打开平台并启动练习环境。

- 导航到 **练习** → **LDAP 枚举** → **Level 1**
- 在“LDAP 组枚举”上点击**启动**
- 等待状态变为**运行中**
- 记下活动实验视图中显示的**目标 IP**

### 第 2 步：枚举所有组

!!! kali "枚举所有组"
    先查询 Groups OU 中的所有组条目：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Groups,dc=financecorp,dc=local" \
      "(objectClass=posixGroup)"
    ```

    查看输出，统计存在多少个组。记下组名、它们的 gidNumber 值以及成员关系属性。

### 第 3 步：尝试 groupOfNames 过滤器

!!! kali "尝试 groupOfNames 过滤器"
    有些组可能使用 `groupOfNames` 对象类而不是 `posixGroup`。运行第二条查询来确认：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Groups,dc=financecorp,dc=local" \
      "(objectClass=groupOfNames)"
    ```

    对比两次查询的结果。注意是否有组只出现在其中一次查询中，并观察 `memberUid`（简单用户名）与 `member`（完整 DN）属性之间的差异。

### 第 4 步：找出管理组

!!! kali "找出 admins 组"
    专门查询目录中权限最高的组。在 FinanceCorp 目录中，该组名为 `admins`：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Groups,dc=financecorp,dc=local" \
      "(cn=admins)"
    ```

    admins 组的成员是任何凭据攻击中优先级最高的目标。记录输出中列出的每个成员；这些账户对环境拥有管理控制权。

### 第 5 步：把用户映射到组

!!! kali "把用户映射到组"
    构建一份“哪些用户属于哪些组”的摘要。你可以用带目标属性的宽范围搜索来获得简洁概览：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Groups,dc=financecorp,dc=local" \
      "(objectClass=posixGroup)" cn memberUid
    ```

    属性列表 `cn memberUid` 把输出限制为仅组名及其成员，从而生成干净的映射。

### 第 6 步：与用户数据交叉比对

把组成员关系与你在练习 7.4 中构建的用户列表进行比对。寻找出现在多个特权组中的用户；同时属于“admins”和“developers”的用户是价值特别高的目标，因为其凭据能访问最广泛的资源集合。

### 第 7 步：用全子树搜索查找 Flag

!!! kali "在整个目录中搜索 Flag"
    `ou=Groups` 下的组条目描述的是成员关系，但 Flag 并不存放在组上。FinanceCorp 把 Flag 放在 `ou=ServiceAccounts` 下 `svc-backup` 服务账户的 `description` 属性中，因此限定在 Groups OU 范围内的搜索无法触及它。从基准 DN 执行一次全子树搜索：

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

> **找到的组总数：** ___________________________
>
> **组摘要：**
>
> | 组名称 | gidNumber | 成员 |
> |-----------|-----------|---------|
> |           |           |         |
> |           |           |         |
> |           |           |         |
> |           |           |         |
>
> **admins 组成员：** ___________________________
>
> **出现在多个组中的用户：** ___________________________
>
> **提交方式：** 在练习页面上按你恢复出的原样输入 Flag，保留 `OCR{...}` 外层包装。
>
> **Flag：** ___________________________

---

### 第 8 步：记录 Flag

Flag 以 `OCR{<flag_here>}` 格式出现在服务账户条目上。复制它，粘贴到平台的**提交 Flag**表单中，然后点击**提交**。

---

## 分析问题

**1. 为什么 Domain Admins 组是 LDAP 枚举中最重要的发现？**

??? note "显示答案"

    Domain Admins 组的成员对整个 Active Directory 域拥有不受限制的控制权。攻陷单个 Domain Admin 账户，就能让攻击者创建账户、修改组成员关系、访问任何资源、部署软件，并提取其他每个用户的凭据。识别出 Domain Admin 用户名，攻击者就能把凭据攻击集中到潜在回报最高的账户上。

**2. `memberUid` 和 `member` 属性在实际使用中有什么区别？**

??? note "显示答案"

    `memberUid` 属性存储简单的用户名字符串（例如 `jmitchell`），而 `member` 属性存储完整的可分辨名称（例如 `uid=jmitchell,ou=Users,dc=financecorp,dc=local`）。`memberUid` 格式更易读，也能直接用于凭据攻击。`member` 格式提供了指向用户条目的完整路径，可用于验证用户是否存在，以及构建更复杂的 LDAP 查询。你的枚举脚本需要同时处理这两种格式。

**3. 映射组成员关系如何帮助确定凭据攻击的优先级？**

??? note "显示答案"

    并非所有用户账户都同等有价值。时间有限的攻击者应当聚焦于授予最高访问级别的账户。组成员关系揭示了哪些账户拥有管理权限、可访问敏感数据，或控制关键基础设施。先攻击 Domain Admin 账户，比暴力破解目录中的每个账户再寄希望于其中某个拥有有用访问权限要高效得多。

---

## 关键要点

- LDAP 组存储在 `ou=Groups` 下，使用 `posixGroup` 或 `groupOfNames` 对象类
- `memberUid` 属性包含简单用户名；`member` 属性包含完整 DN
- Domain Admins 是优先级最高的组；其成员拥有对整个域的完全控制权
- 把组成员关系与用户账户交叉比对，可以揭示应当先瞄准哪些账户
- 用 `(cn=Group Name)` 按特定组名查询，可以检查单个组
- 既然你已经梳理出用户和组，下一个练习将把所有技术组合成一套完整的枚举方法
