# OpenCyberRange 用户手册

OpenCyberRange 是一个用于动手实践网络安全训练的自托管平台。它提供基于浏览器的
靶场练习，通过每用户独立的 WireGuard VPN 限制对这些靶场的访问，将练习组织成
赛道与教师课程，并为运维人员提供涵盖用户、会话与基础设施的完整管理
控制台。

本手册涵盖从学生首次登录、课程教学到服务器管理的整个平台。
首次阅读时请从头到尾通读，
或直接跳到与你角色相符的章节。

## 平台如何协同工作

浏览器与 nginx 前端通信，前端提供单页应用并代理 API。
FastAPI 后端针对 PostgreSQL 数据库负责认证、靶场编排和课程逻辑，
并驱动 Docker 启动和停止
每位学生使用的靶场容器。学生通过 WireGuard VPN 隧道
访问这些靶场容器。

```mermaid
flowchart LR
  U[学生浏览器] --> FE[前端 nginx]
  FE -->|/api| BE[后端 FastAPI]
  BE --> DB[(PostgreSQL)]
  BE -->|启动和停止| L[靶场容器]
  U -. WireGuard VPN .-> L
```

## 从何处开始

- 初次使用？从[快速入门](01_Getting_Started/01_Platform_Overview.md)开始。
- 正在做练习？参见[学生指南](02_Student_Guide/01_Student_Dashboard.md)
  和 [VPN 配置指南](05_VPN_Setup_Guide/01_VPN_Overview.md)。
- 需要了解 Flag、计分和靶场时限的准确规则？参见
  [靶场工作流参考](06_Lab_Workflow_Reference/01_Lab_Lifecycle_Overview.md)。
- 遇到问题？参见[故障排查](07_Troubleshooting/01_Login_Issues.md)。
- 正在授课？参见[教师指南](03_Instructor_Guide/01_Instructor_Dashboard.md)。
- 正在运维服务器？参见[服务器部署](00_Server_Deployment/01_Prerequisites.md)
  和[管理员指南](04_Admin_Guide/01_Admin_Panel_Overview.md)。
