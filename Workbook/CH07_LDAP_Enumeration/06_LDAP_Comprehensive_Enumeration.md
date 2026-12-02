# 练习 7.6：LDAP 综合枚举

## 开始之前

在练习 7.1 到 7.5 中，你逐步学习了 LDAP 枚举的每个环节；检测服务、测试匿名绑定、发现基准 DN、提取用户，以及映射组。真实的渗透测试人员会把所有这些步骤作为一套方法一次性执行。在本练习中，你将把每项技术组合成对 FinanceCorp LDAP 目录的一次完整枚举。

## 场景

你正在收尾 FinanceCorp 渗透测试的 LDAP 枚举阶段。团队负责人要求你产出一份单一而详尽的报告，说明 LDAP 目录向未经认证的攻击者暴露了哪些内容。你的交付物是一份完整的目录转储：服务版本、基准 DN、每个组织单位、每个用户账户、每个组及其成员，以及目录中任何可见的敏感数据。请在一次会话中跑完从检测到提取的整套方法。

## 你的目标

- 按顺序执行完整的 LDAP 枚举方法
- 把 Nmap 检测与 ldapsearch 查询结合起来，实现完整覆盖
- 提取并整理所有目录数据：OU、用户、组和属性
- 识别目录中敏感或值得关注的数据模式
- 产出适合渗透测试报告的结构化摘要
- 取得嵌入在目录数据中的 Flag

---

## 背景：LDAP 枚举方法论

专业渗透测试人员在枚举 LDAP 时遵循结构化的方法。每一步都建立在上一步之上，跳过步骤就意味着遗漏信息。完整流程包含六个阶段，与你已经完成的实验一一对应。

```mermaid
graph TD
    A["1. 服务检测<br/>nmap -p 389 -sV"]
    A --> B["2. 匿名绑定测试<br/>ldapsearch -x -H -b"]
    B --> C["3. 基准 DN 发现<br/>root DSE 查询"]
    C --> D["4. OU 枚举<br/>organizationalUnit 过滤器"]
    D --> E["5. 用户提取<br/>inetOrgPerson 过滤器"]
    E --> F["6. 组映射<br/>posixGroup / groupOfNames"]
    F --> G["完整目录画像"]

    style A fill:#4a90d9,color:#fff
    style G fill:#6aaa64,color:#fff
```

按顺序执行这些步骤可以确保不遗漏任何内容。Nmap 扫描确认服务正在运行并识别出软件。匿名绑定测试判断是否需要凭据。root DSE 查询发现基准 DN。此后，有针对性的查询会提取组织结构、用户账户和组成员关系。

除了逐个执行 ldapsearch 查询，你还可以用一条命令完成整份目录转储。从基准 DN 发起通配符搜索会返回目录中的每个条目，这很适合作为最后一轮清扫，用来捕获针对性查询可能遗漏的任何内容。

Nmap 的 LDAP 脚本还提供自动化枚举，可与手工 ldapsearch 查询相互补充。同时运行这两个工具能确保你获得尽可能完整的画面；每个工具都可能提取到另一个工具遗漏的数据。

## 工具入门：完整目录转储与 Nmap LDAP 脚本

有两项技术构成了彻底枚举的核心：ldapsearch 通配符转储和 Nmap LDAP 脚本套件。

!!! kali "用 ldapsearch 执行完整目录转储"
    把 `<target_ip>` 替换为活动实验视图中显示的目标 IP。下面的通配符查询一次取出整个目录。

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "dc=financecorp,dc=local" \
      "(objectclass=*)"
    ```

    通配符过滤器 `(objectclass=*)` 匹配目录中的每个条目。与域级基准 DN 结合后，这条查询会返回完整的目录树；包括每个 OU、用户、组以及目录中存放的任何其他对象。

!!! kali "Nmap 完整 LDAP 扫描"
    Nmap 的 LDAP 脚本可自动完成其中大部分枚举工作。下面的命令针对 389 端口运行三个脚本。

    ```bash
    nmap -p 389 -sV --script=ldap-rootdse,ldap-search,ldap-brute <target_ip>
    ```

    这条命令中的脚本各有不同功能：

    | 脚本 | 用途 |
    |--------|---------|
    | `ldap-rootdse` | 提取 root DSE 信息（基准 DN、支持的版本） |
    | `ldap-search` | 执行自动化 LDAP 搜索并返回目录条目 |
    | `ldap-brute` | 使用常见凭据组合尝试 LDAP 绑定 |

**完整流程中的针对性查询：**

| 查询目标 | ldapsearch 命令 |
|-------------|-------------------|
| root DSE | `ldapsearch -x -H ldap://<target_ip> -b "" -s base "(objectclass=*)"` |
| 所有 OU | `ldapsearch -x -H ldap://<target_ip> -b "dc=financecorp,dc=local" "(objectClass=organizationalUnit)"` |
| 所有用户 | `ldapsearch -x -H ldap://<target_ip> -b "ou=Users,dc=financecorp,dc=local" "(objectClass=inetOrgPerson)"` |
| 所有组 | `ldapsearch -x -H ldap://<target_ip> -b "ou=Groups,dc=financecorp,dc=local" "(objectClass=posixGroup)"` |
| 特定用户 | `ldapsearch -x -H ldap://<target_ip> -b "dc=financecorp,dc=local" "(uid=jmitchell)"` |
| 特定组 | `ldapsearch -x -H ldap://<target_ip> -b "dc=financecorp,dc=local" "(cn=admins)"` |

---

## 操作步骤

### 第 1 步：启动练习

在浏览器中打开平台并启动练习环境。

- 导航到 **练习** → **LDAP 枚举** → **Level 1**
- 在“LDAP 综合枚举”上点击**启动**
- 等待状态变为**运行中**
- 记下活动实验视图中显示的**目标 IP**

### 第 2 步：检测 LDAP 服务

!!! kali "检测 LDAP 服务"
    从服务检测开始这套方法。运行带版本检测和 LDAP 脚本的 Nmap 扫描：

    ```bash
    nmap -p 389 -sV --script=ldap-rootdse,ldap-search <target_ip>
    ```

    记下服务版本（OpenLDAP / slapd）、root DSE 输出中的基准 DN，以及脚本返回的任何目录条目。把 Nmap 脚本结果与你在前面实验中用 ldapsearch 得到的结果进行对比。

### 第 3 步：确认匿名绑定访问

!!! kali "确认匿名绑定访问"
    针对基准 DN 运行一次简单的 ldapsearch，验证匿名查询仍然可用：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "dc=financecorp,dc=local" \
      "(objectclass=*)" \
      dn
    ```

    只请求 `dn` 作为唯一属性，会仅返回每个条目的可分辨名称，让你在不获取完整属性数据的情况下获得目录中每个对象的紧凑概览。响应成功即确认允许匿名绑定访问。

### 第 4 步：从 root DSE 发现基准 DN

!!! kali "从 root DSE 发现基准 DN"
    即使你已经知道基准 DN，也要把发现步骤作为完整方法的一部分加以练习：

    ```bash
    ldapsearch -x -H ldap://<target_ip> -b "" -s base "(objectclass=*)"
    ```

    记录 `namingContexts` 的值。在真实的评估中，你应当总是从这里开始，而不是假定自己已经知道域名。

### 第 5 步：枚举组织单位

!!! kali "枚举组织单位"
    通过查询所有 OU 来梳理目录结构：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "dc=financecorp,dc=local" \
      "(objectClass=organizationalUnit)" \
      ou description
    ```

    只请求 `ou` 和 `description` 属性，会得到一份简洁的容器清单。记下每个 OU 名称；它们告诉你组织如何组织其目录。

### 第 6 步：提取所有用户账户

!!! kali "提取所有用户账户"
    用关键属性取出完整的用户清单：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Users,dc=financecorp,dc=local" \
      "(objectClass=inetOrgPerson)" \
      uid cn sn mail uidNumber gidNumber
    ```

    统计用户条目的总数。把每个用户名、全名和电子邮件地址记录到你的发现表格中。

### 第 7 步：映射所有组成员关系

!!! kali "映射所有组成员关系"
    提取组及其成员：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Groups,dc=financecorp,dc=local" \
      "(objectClass=posixGroup)" \
      cn gidNumber memberUid
    ```

    同时检查 groupOfNames 条目：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "ou=Groups,dc=financecorp,dc=local" \
      "(objectClass=groupOfNames)" \
      cn member
    ```

    把组成员与你第 6 步得到的用户列表交叉比对。找出同时属于多个特权组的用户。

### 第 8 步：执行完整目录转储

!!! kali "执行完整目录转储"
    作为最后一轮清扫，转储整个目录，以捕获针对性查询遗漏的任何内容：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "dc=financecorp,dc=local" \
      "(objectclass=*)"
    ```

    浏览完整输出，寻找此前查询中未出现的条目；存放于 Users 和 Groups OU 之外的对象、`ou=ServiceAccounts` 下的服务账户，或带有异常属性的条目。Flag 位于 `svc-backup` 服务账户的 `description` 属性中，因此快速找到它的方法是用 grep 过滤转储结果：

    ```bash
    ldapsearch -x -H ldap://<target_ip> \
      -b "dc=financecorp,dc=local" \
      "(objectclass=*)" | grep "OCR{"
    ```

---

### 记录你的发现

> **服务检测：**
>
> | 字段 | 值 |
> |-------|-------|
> | 服务 | |
> | 版本 | |
> | 基准 DN | |
>
> **匿名绑定：** 允许 / 拒绝
>
> **组织单位：**
>
> | OU 名称 | 描述 |
> |---------|------------|
> |         |            |
> |         |            |
> |         |            |
>
> **用户账户：**
>
> | uid | cn | mail | uidNumber |
> |-----|-----|------|-----------|
> |     |     |      |           |
> |     |     |      |           |
> |     |     |      |           |
>
> **组与成员：**
>
> | 组名称 | 成员 |
> |-----------|---------|
> |           |         |
> |           |         |
> |           |         |
>
> **Domain Admin 账户：** ___________________________
>
> **目录条目总数：** ___________________________
>
> **提交方式：** 在练习页面上按你恢复出的原样输入 Flag，保留 `OCR{...}` 外层包装。
>
> **Flag：** ___________________________

---

### 第 9 步：记录 Flag

Flag 以 `OCR{<flag_here>}` 格式出现在目录数据中。复制它，粘贴到平台的**提交 Flag**表单中，然后点击**提交**。

---

## 分析问题

**1. 在彻底枚举时，为什么同时运行 Nmap 脚本和手工 ldapsearch 查询很重要？**

??? note "显示答案"

    每个工具都可能提取到另一个工具遗漏的数据。Nmap LDAP 脚本使用预定义的查询模式，适合快速发现，但可能不会搜索每个 OU，也不会应用每个相关过滤器。手工 ldapsearch 查询让你能定位特定容器、按确切的类过滤，并请求特定属性。同时运行两个工具可以确保最完整的覆盖。在专业评估中，漏掉单个账户或组，可能就意味着错过了攻陷整个域的路径。

**2. 在真实的渗透测试中，你会如何在报告中整理和呈现这些 LDAP 数据？**

??? note "显示答案"

    专业报告会包含发现摘要（匿名绑定已启用、暴露了 N 个用户、可枚举 N 个组）、针对匿名绑定配置错误的风险评级、完整的用户列表表格、显示哪些用户属于哪些组并突出权限级别的组成员关系矩阵，以及具体的修复建议。原始 ldapsearch 输出会放入附录。执行摘要会聚焦业务影响；即未经认证的攻击者可以枚举整个目录。

**3. 你会向 FinanceCorp 团队建议哪些修复步骤？**

??? note "显示答案"

    首要建议是禁用匿名 LDAP 绑定，让所有查询都要求认证。应配置访问控制列表（ACL）来限制已认证用户可以读取哪些属性；并非每个人都需要看到每个条目上的每个属性。LDAP 流量应使用 LDAPS（636 端口）或 StartTLS 加密，以防凭据被嗅探。诸如口令哈希之类的敏感属性应仅限管理账户读取。网络分段应限制哪些系统能够访问 389 端口。

---

## 关键要点

- 完整的 LDAP 枚举遵循结构化方法：检测、绑定、发现基准 DN、枚举 OU、提取用户、映射组
- 同时运行 Nmap LDAP 脚本和手工 ldapsearch 查询可以提供最完整的覆盖
- 用 `(objectclass=*)` 执行完整目录转储，可以捕获针对性查询可能遗漏的条目
- 把用户和组交叉比对，可以揭示凭据攻击中价值最高的目标
- 你在本章收集的枚举数据会直接用于第 8 章；在那里你将用发现的账户测试凭据
