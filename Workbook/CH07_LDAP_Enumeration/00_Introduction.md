# 第 7 章：LDAP 枚举

## 为什么 LDAP 很重要

大多数企业网络依赖集中式目录来管理用户账户、组成员关系和访问策略。在 Windows 环境中，Active Directory 就是这样的目录，而它使用 LDAP 通信。能够查询 LDAP 服务的攻击者可以提取用户名、电子邮件地址、组成员关系、组织结构，有时甚至包括与密码相关的属性，而这一切都不需要任何专门的漏洞利用。

LDAP 枚举是现有最安静、最高产的侦察技术之一。一条构造良好的查询就能返回组织中的每一个用户账户。当允许匿名访问时，所有这类信息对任何能够访问 389 端口的人都是可用的。

## 什么是 LDAP？

LDAP 是**轻量级目录访问协议**的缩写。它是一种通过网络访问和查询目录服务的标准协议。目录服务就像网络的电话簿；它以层级树的形式存储关于用户、组、计算机和其他资源的结构化记录。

LDAP 通常运行在 **389 端口**（未加密）或 **636 端口**（LDAPS，使用 TLS 加密）。在 Windows 环境中，每台 Active Directory 域控制器都运行着 LDAP 服务。在 Linux 环境中，**OpenLDAP**（即 `slapd` 守护进程）提供相同的功能。FinanceCorp 实验目标运行的是配置为模拟 Active Directory 环境的 OpenLDAP。

SMB 让你访问共享文件和打印机，而 LDAP 不同，它让你访问的是**关于组织本身的结构化数据**。用户账户、组成员关系、组织单位、电子邮件地址和访问策略都以条目的形式存储在 LDAP 目录中。查询 LDAP 不会下载文件；它是从数据库中读取记录。

## LDAP 与 Active Directory 的关系

Active Directory（AD）是 Microsoft 对目录服务的实现。LDAP 是客户端用来与它通信的协议。当 Windows 工作站检查某个用户是否属于“Domain Admins”组时，它会向域控制器发送一条 LDAP 查询。当电子邮件客户端查找同事的地址时，该查询同样经由 LDAP 完成。

在许多情况下，攻击 LDAP 就等同于攻击 Active Directory 的数据层。你在本章学到的枚举技术可直接应用于真实的 AD 环境；唯一的区别是 FinanceCorp 实验环境运行的是 OpenLDAP，而不是 Microsoft 的实现。

## 可分辨名称（DN）

LDAP 目录中的每个对象都由其**可分辨名称（DN）**标识：这是一条描述该对象在目录树中所处位置的唯一路径。理解 DN 结构对于编写有效的查询至关重要。

DN 的各个组成部分遵循统一的命名约定：

| 缩写 | 含义 | 示例 |
|-------------|---------|---------|
| `dc` | 域组件 | `dc=financecorp,dc=local` |
| `ou` | 组织单位 | `ou=Users,dc=financecorp,dc=local` |
| `cn` | 通用名称 | `uid=jmitchell,ou=Users,dc=financecorp,dc=local` |

完整的 DN 从最具体（左侧）读到最笼统（右侧）。条目 `uid=jmitchell,ou=Users,dc=financecorp,dc=local` 描述的是位于“financecorp.local”域中“Users”组织单位内、名为“jmitchell”的用户。

**基准 DN**（域根）之下的目录树被组织成称为组织单位（OU）的容器。FinanceCorp 目录把用户放在 `ou=Users` 下，把安全组放在 `ou=Groups` 下，把服务账户放在 `ou=ServiceAccounts` 下。学会在这棵树结构中定位，是你在本章要培养的核心技能。

```mermaid
graph TD
    A["dc=financecorp,dc=local"] --> B["ou=Users"]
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

---

## 你将学到什么？

到本章结束时，你将能够：

- 使用 Nmap 检测目标上正在运行的 LDAP 服务
- 测试服务器是否允许匿名（未经认证的）LDAP 查询
- 发现锚定整棵目录树的基准 DN
- 从目录中提取用户账户及其属性
- 枚举安全组和组成员关系
- 综合运用上述所有技术，完成一次彻底的 LDAP 枚举

## 实验进阶

每个实验都建立在前一个实验之上，遵循渗透测试人员针对真实 Active Directory 环境时会采用的相同方法论：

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

| 练习 | 标题 | 主要工具 | 新增内容 |
|-----|-------|-------------|-------------|
| 7.1 | LDAP 服务检测 | `nmap` | 确认 LDAP 正在运行并识别该服务 |
| 7.2 | 匿名绑定测试 | `ldapsearch` | 判断在没有凭据的情况下查询是否可用 |
| 7.3 | 基准 DN 枚举 | `ldapsearch` | 发现目录树的根 |
| 7.4 | 用户枚举 | `ldapsearch` | 提取用户账户与属性 |
| 7.5 | 组枚举 | `ldapsearch` | 梳理安全组与成员关系 |
| 7.6 | 综合枚举 | `ldapsearch` + `nmap` | 一次提取完整目录 |

## 开始之前

在开始练习 7.1 之前，请确认以下条件均已具备：

- [ ] 你已完成第 1 章至第 6 章，并能熟练运行 Nmap 扫描和使用命令行
- [ ] 你的 VPN 已连接并工作正常
- [ ] 你的 Kali Linux 虚拟机上已打开一个终端
- [ ] 你已确认与实验网络的连通性
- [ ] 你明白 LDAP 是目录查询协议，而不是文件共享协议；你是在读取数据库，而不是浏览文件夹
