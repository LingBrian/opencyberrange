# 架构

架构页描述 OpenCyberRange 如何运行：容器栈、网络与 IP 方案、防火墙模型、靶场启动，以及 wiki 交付。在你运维靶场、调试安装或规划容量时阅读本页。

## 容器栈

平台运行 `docker-compose.yml` 中定义的三个核心容器。后端挂载 Docker socket，以便按需启动靶场容器。

下图展示核心服务、它们的端口以及关键挂载。

```mermaid
flowchart TB
    subgraph Core[核心容器]
        FE[ocr-frontend nginx 80 443]
        BE[ocr-backend uvicorn FastAPI 127.0.0.1 8000]
        DB[ocr-db postgres 15 alpine 5432]
    end
    Sock[/var/run/docker.sock/]
    LabsDir[labs 目录挂载]
    Lab[启动的靶场容器 10.100.x]
    FE -->|代理| BE
    BE --> DB
    BE -->|挂载| Sock
    BE -->|挂载| LabsDir
    BE -->|通过 socket 启动| Lab
```

| 容器 | 镜像 | 绑定 | 角色 |
|-----------|-------|---------|------|
| `ocr-frontend` | nginx | 80 和 443 | 提供 SPA 与内置的 wiki，代理 API |
| `ocr-backend` | uvicorn / FastAPI | 127.0.0.1:8000 | API、靶场编排、应用防火墙 |
| `ocr-db` | postgres:15-alpine | 内部 5432 | PostgreSQL，`max_connections=300` |

后端挂载 Docker socket、labs 目录以及 workbook 技能。

!!! note "工作进程数是动态的"
    后端按 `(nproc * 2) + 1` 计算其工作进程数，上限为 17。该数量并非固定，因此更大的主机会运行更多工作进程。

!!! warning "内存中的状态不会在工作进程之间共享"
    在运行多个工作进程时，某个工作进程在模块级持有的 Python 字典对其它工作进程不可见。在一个请求中写入的值，在下一个请求中可能读回为空。任何必须跨请求存活的状态都使用 `/tmp` 下基于文件的存储，而不是模块级变量。当你调试间歇性的空响应时请记住这一点。

## 网络与 IP 方案

学生 VPN 客户端位于 `10.0.0.x`。靶场网络位于 `10.100.0.0/16` 下，每个用户会话一个 `10.100.x` 子网。

下图展示客户端穿越 VPN 到达其靶场子网。

```mermaid
flowchart LR
    Client[客户端 10.0.0.x]
    WG[wg0 WireGuard]
    Lab[靶场子网 10.100.x]
    Client --> WG
    WG --> Lab
```

| 网段 | 用途 |
|-------|---------|
| `10.0.0.x` | VPN 客户端（WireGuard） |
| `10.100.0.0/16` | 靶场网络，每个会话一个 `10.100.x` 子网 |

## 防火墙模型

防火墙将 OCR 子网与外部接口隔离，同时保持已发布端口可达。`DOCKER-USER` 的 DROP 规则阻止外部接口访问 OCR 子网。已发布端口不受影响，因为 `PREROUTING` 中的 DNAT 在 `FORWARD` 链之前运行。

这些规则在后端启动时自动应用。下图展示启动序列。

```mermaid
sequenceDiagram
    participant BE as 后端启动
    participant PM as Peer Manager
    participant DM as Docker Manager
    participant FS as iptables rules.v4
    BE->>PM: POST /firewall/ensure
    BE->>DM: ensure_lab_network_isolation
    BE->>DM: ensure_inbound_isolation
    DM->>FS: 持久化 rules.v4
    Note over BE,FS: ocr-vpn-firewall.service 在启动时重新应用
```

由于规则在后端启动时应用，重启即可自行修复防火墙，无需手动步骤。规则还会持久化到 `/etc/iptables/rules.v4`，并通过 `ocr-vpn-firewall.service` 重新应用。相关的靶场访问行为见[前置解锁如何工作](../06_Lab_Workflow_Reference/02_How_Prerequisite_Unlocking_Works.md)，隔离相关症状见[无法访问靶场目标](../07_Troubleshooting/05_Cannot_Reach_Lab_Target.md)。

## 靶场启动流程

当学生启动一个靶场时，后端使用 Docker socket 在一个全新的 `10.100.x` 子网上创建按会话隔离的容器。

```mermaid
sequenceDiagram
    participant S as 学生
    participant BE as 后端
    participant D as Docker socket
    participant L as 靶场容器
    S->>BE: 启动靶场
    BE->>D: 创建网络与容器
    D->>L: 在 10.100.x 上启动
    BE-->>S: 会话运行中，显示目标 IP
```

完整的会话生命周期见[靶场生命周期概览](../06_Lab_Workflow_Reference/01_Lab_Lifecycle_Overview.md)。

## Wiki 交付

Wiki 内容在构建时被烘焙进前端镜像。前端 Dockerfile 是一个多阶段构建：node 阶段构建 SPA，然后 nginx 阶段将构建好的站点和 `wiki/` 目录树复制到 `/usr/share/nginx/wiki/`。带命名空间的目录树包含 `range/`、`course/`、`reference/` 和 `index.html`。

```mermaid
flowchart LR
    Src[前端源代码加 wiki 目录树] --> Node[node 构建阶段]
    Node --> Dist[dist SPA]
    Dist --> Nginx[nginx 镜像]
    Wiki[wiki 目录树 COPY] --> Nginx
    Nginx --> FE[ocr-frontend 提供 SPA 与 wiki]
```

!!! warning "不要用 docker cp 复制 wiki 内容"
    Wiki 内容通过镜像烘焙发布。用 `docker cp` 将文件复制进运行中的容器，会在下次容器重建时丢失。要更改 wiki 内容，请重新构建前端镜像并启动它。

## 安装阶段序列

完整服务器安装程序按顺序运行八个阶段。下图展示该序列。

```mermaid
flowchart TD
    P1[1 软件包] --> P2[2 IP 转发]
    P2 --> P3[3 WireGuard]
    P3 --> P4[4 Peer Manager API]
    P4 --> P5[5 VPN 防火墙规则]
    P5 --> P6[6 防火墙端口]
    P6 --> P7[7 平台安装]
    P7 --> P8[8 验证]
```

## 安全模型

一个模拟（impersonation）只读中间件强制规定：管理员在查看学生账户时无法修改数据——在模拟期间对 POST、PUT、DELETE 和 PATCH 返回 403，仅将 impersonate、exit 和 change-password 动作列入白名单。管理员视图为纯观察。

## 模式变更

平台没有迁移框架。模式变更通过针对运行中数据库的手动 `ALTER TABLE` 语句来应用。

!!! warning "请手动规划模式变更"
    当更新新增一列时，你需要自行运行相应的 `ALTER TABLE`。应用不会在启动时迁移模式，因此缺失的列会表现为运行时错误，而不是自动应用的变更。
