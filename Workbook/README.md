# Windows 渗透测试：学员工作簿

## 什么是工作簿？

《用户手册》说明平台如何运作。工作簿则带你走完实际的实验：输入什么、输出意味着什么、在哪里记录你的发现，以及每一步为什么重要。可以把它看作一位向导，在你完成每个练习时陪在你身边。

每一章对应 Windows 路径中的一个等级。在每一章内，每个实验都以一份自包含的操作步骤呈现，包含：

- **背景**解释你即将使用的协议、服务或技术；面向第一次接触它的人编写
- **工具入门**涵盖你将运行的特定工具命令、每个标志的作用，以及如何阅读输出
- **操作步骤**逐步引导你完成实验，并在过程中提示你记录实际发现
- **分析问题**要求你解读自己发现的内容并理解其含义，而不是仅仅复制输出
- **关键要点**总结你学到了什么，以及它如何与下一个实验衔接

---

## 工作簿的结构

Windows 路径共有 9 个等级、51 个实验。每个等级在工作簿中成为一章：

```
Workbook/
├── README.md                          ← You are here
│
├── CH01_Enumeration/
│   ├── 00_Introduction.md             ← What enumeration is and why it matters
│   ├── 01_Basic_Port_Scan.md          ← Lab 1.1 walkthrough
│   ├── 02_Multiple_Port_Discovery.md  ← Lab 1.2 walkthrough
│   ├── 03_Service_Version_Detection.md
│   ├── 04_OS_Detection.md
│   ├── 05_Comprehensive_Enumeration.md
│   └── 06_Chapter_Review.md           ← Recap, self-assessment, cheat sheet
│
├── CH02_SMB_Reconnaissance/
│   ├── 00_Introduction.md             ← What SMB is, how file sharing works
│   ├── 01_Connection_Test.md          ← Lab 2.1 walkthrough
│   ├── ...                            ← Labs 2.2 through 2.8
│   └── 09_Chapter_Review.md
│
├── CH03_SMB_Credential_Attacks/
│   ├── 00_Introduction.md             ← What credential attacks are and where passwords come from
│   ├── ...                            ← Labs 3.1 through 3.5
│   └── 06_Chapter_Review.md
│
├── CH04_RDP/
│   ├── 00_Introduction.md             ← What Remote Desktop Protocol is and where you see it
│   ├── ...                            ← Labs 4.1 through 4.6
│   └── 07_Chapter_Review.md
│
├── CH05_WinRM/
│   ├── 00_Introduction.md             ← What Windows Remote Management is and when admins use it
│   ├── ...                            ← Labs 5.1 through 5.6
│   └── 07_Chapter_Review.md
│
├── CH06_MSSQL/
│   ├── 00_Introduction.md             ← What MS-SQL is and why databases are high-value targets
│   ├── ...                            ← Labs 6.1 through 6.7
│   └── 08_Chapter_Review.md
│
├── CH07_LDAP/
│   ├── 00_Introduction.md             ← What LDAP and Active Directory are
│   ├── ...                            ← Labs 7.1 through 7.6
│   └── 07_Chapter_Review.md
│
├── CH08_Credential_Reuse/
│   ├── 00_Introduction.md             ← Why one password can compromise an entire network
│   ├── ...                            ← Labs 8.1 through 8.5
│   └── 06_Chapter_Review.md
│
└── CH09_Complete_Assessment/
    ├── 00_Introduction.md             ← Putting it all together into a real engagement
    ├── ...                            ← Labs 9.1 through 9.3
    └── 04_Chapter_Review.md
```

---

## 章节结构

每一章都遵循相同的结构，这样你总能知道会遇到什么：

```mermaid
graph TD
    A["简介"] --> B["工具入门"]
    B --> C["实验操作步骤"]
    C --> D["章节复习"]

    style A fill:#4a90d9,color:#fff
    style B fill:#6aaa64,color:#fff
    style C fill:#e8a735,color:#fff
    style D fill:#4a90d9,color:#fff
```

| 部分 | 包含内容 |
|---------|-----------------|
| **简介** | 协议背景、攻击者为何以它为目标、真实世界背景 |
| **工具入门** | 你将使用的命令、每个标志的作用、如何阅读输出 |
| **实验操作步骤** | 逐步指导、记录你的发现、解读结果 |
| **章节复习** | 关键要点、自我评估测验、命令速查表 |

### 章节简介（00_Introduction.md）

每一章都以 2-3 页的背景开篇，用平实的语言解释协议或服务。简介回答三个问题：

1. **它是什么？**：该服务在正常 IT 环境中的作用（例如，“SMB 是 Windows 用来在网络中共享文件和打印机的协议”）
2. **攻击者为何在意？**：是什么让该服务成为目标（例如，“SMB 常常默认允许匿名访问，这意味着网络上的任何人都可以在没有口令的情况下列出共享文件夹”）
3. **你在本章将学到什么？**：预告接下来的实验将教的技能，并对应到真实世界的渗透测试方法论

### 工具入门（嵌入每个操作步骤中）

在某个工具第一次被使用之前，操作步骤会包含一个入门小节，解释：

- 该工具用一句话说明的作用
- 确切的命令语法，并解释每一个标志
- 一段示例输出，展示成功结果是什么样
- 常见错误，以及它们看起来是什么样

### 实验操作步骤（每个实验一份）

每个实验的操作步骤都是工作簿的核心。它引导学员完成练习，同时讲授背后的概念。操作步骤的格式是：

> **开始之前**：前提条件、VPN 检查、上一个实验应当教给你的内容
>
> **场景**：叙述性背景（取自平台）
>
> **你的目标**：你需要完成的事情
>
> **逐步操作**：带有以下内容的指导说明：
> - 要运行的确切命令
> - 对该命令做什么、以及你为什么运行它的解释
> - 一个“记录你的发现”框，用于写下你的实际输出
> - 一个“理解输出”小节，解释每一行的含义
>
> **分析问题**：2-4 个迫使你跳出命令本身去思考的问题：
> - “为什么这次扫描恰好返回这些端口？”
> - “服务版本告诉了你哪些潜在漏洞？”
> - “如果你是系统管理员，你会如何阻止你刚刚做的事？”
>
> **关键要点**：3-5 条要点，总结该实验教会你的内容

### 章节复习（每章最后一个文件）

每一章都以一个复习页面结束，其中包含：

- 本章覆盖内容及其重要性的**概要**
- 用于检验理解程度的**自我评估测验**（5-10 道题）
- 一份**命令速查表**，列出本章用过的每条命令并附简要说明
- 一个**“串联知识点”**小节，说明本章的技能如何衔接下一章

---

## 实验操作步骤格式：详细拆解

每个单独的实验操作步骤都使用以下模板：

```
# Lab X.Y: [Lab Title]

## Before You Begin
- Prerequisites and prior knowledge
- VPN connectivity check

## Scenario
[Platform scenario text]

## Your Objectives
[Platform objectives]

## Background: [Concept Name]
[2-3 paragraphs explaining the concept for the first time]

## Tool Primer: [Tool Name]
[Command syntax, flag explanations, sample output]

## Walkthrough

### Step 1: [Action]
[Why you are doing this]
[Exact command]
[What to look for in the output]

**Record Your Findings**
> [Prompt for what to write down]

### Step 2: [Action]
...

## Analysis Questions
1. [Question requiring interpretation]
2. [Question connecting to real-world context]
3. [Question about defensive countermeasures]

## Key Takeaways
- [What you learned]
- [How it connects to the next lab]
```

---

## 进阶地图

这 9 章按照刻意安排的顺序彼此衔接。每一章都假设你已完成上一章：

```mermaid
graph TD
    A["CH01：枚举"] --> B["CH02：SMB 侦察"]
    B --> C["CH03：SMB 凭据"]
    A --> D["CH04：RDP"]
    A --> E["CH05：WinRM"]
    A --> F["CH06：MSSQL"]
    A --> G["CH07：LDAP"]
    C --> H["CH08：凭据复用"]
    D --> H
    E --> H
    F --> H
    G --> H
    H --> I["CH09：评估"]

    style A fill:#4a90d9,color:#fff
    style I fill:#6aaa64,color:#fff
    style H fill:#e8a735,color:#fff
```

第 1 章（枚举）为之后每一章提供输入，因为扫描是每一次攻击的基础。第 2-7 章可以按任意顺序完成（它们各自聚焦不同的服务），但它们最终都汇聚到第 8 章（凭据复用），由该章把各项服务串联起来。第 9 章是收官之作；一次运用所学全部内容的完整渗透测试。
