# 前置条件与规模规划

在安装 OpenCyberRange 之前，你需要规划主机规模、开放正确的端口，并确认 Docker 可用。请先阅读本页，然后按[本地部署](02_Local_Deployment.md)或[云部署](03_Cloud_Deployment.md)进行操作。

## 操作系统

使用 Ubuntu 22.04 LTS 或更新的基于 Debian 的发行版。安装脚本会通过 `apt` 安装所有依赖，因此使用全新的服务器安装是最简单的起点。

## 硬件

主机运行三个核心容器，外加学生启动的每一个靶场容器。请按你预期同时运行的最大班级规模来规划。

| 资源 | 最低配置 | 推荐配置（20 人以上） |
|----------|---------|----------------------------|
| CPU 核心 | 4 | 8 或更多 |
| 内存 | 32 GB | 64 GB |
| 磁盘（评估用途） | 100 GB | 100 GB |
| 磁盘（生产环境，预构建镜像） | 500 GB | 500 GB |

CPU 核心数的影响不止于原始吞吐量：后端根据主机 CPU 计算其工作进程数，因此处理器规模不足会降低并发能力。工作进程数的计算公式见[架构](06_Architecture.md)。

预构建的靶场镜像在生产主机上大约占用 200 GB。按需构建镜像的评估安装则可控制在 100 GB 以内。

## 内存与 RangeBox 容量

RAM 是决定主机能同时服务多大规模班级的资源，其中大部分都分配给了 RangeBox，也就是学生在跳过 VPN 时使用的浏览器内 Kali 和 Ubuntu 桌面。每个租户都有可预测的资源占用：

| 租户 | 大致内存占用 | 运行时机 |
|--------|-----------------|--------------|
| 基础平台（后端、数据库、前端、VPN 管理器） | 约 3 GB | 始终运行 |
| 每个 RangeBox 桌面 | 硬上限 2 GB | 每个活动盒子 |

平台会自行决定 RangeBox 的并发规模：它按服务器空闲内存能容纳的数量启动 RangeBox，同时为其它一切保留一部分内存（默认 8 GB），仪表盘上的容量计量器反映实际可用的容量。你无需手动调整盒子数量。如需调整行为，可使用两个环境变量：

- `RANGEBOX_MEM_RESERVE_GB` 提高或降低为平台保留的空闲内存。
- `MAX_CONCURRENT_RANGEBOXES` 固定一个上限，并禁用自动规模计算。

一个粗略的规划预算：`RAM = 3 GB base + (peak concurrent RangeBoxes x 2 GB) + 8 GB reserve`。一个 25 人的班级在 64 GB 下可从容运行。

## 网络端口

平台只对外暴露一小组固定端口。后端 API 从不公开。

| 端口 | 协议 | 暴露范围 | 用途 |
|------|----------|----------|---------|
| 80 | TCP | 公开 | 前端 HTTP，存在证书时重定向到 HTTPS |
| 443 | TCP | 公开 | 前端 HTTPS |
| 51820 | UDP | 公开 | WireGuard VPN |
| 5555 | TCP | 公开 | 通过 WebSocket 承载 VPN 的 WSTunnel 回退方案 |
| 8000 | TCP | 仅环回 | 后端 API，绑定到 127.0.0.1 |
| 5432 | TCP | 内部 | PostgreSQL，仅容器网络 |

下图展示哪些接口面向互联网、哪些只在主机内部。

```mermaid
flowchart TB
    Student[学生设备]
    subgraph Host[靶场服务器]
        FE[ocr-frontend nginx 80 443]
        WG[WireGuard 51820 UDP]
        WS[WSTunnel 5555 TCP]
        BE[ocr-backend 127.0.0.1 8000]
        DB[ocr-db postgres 5432]
    end
    Student -->|公开| FE
    Student -->|公开| WG
    Student -->|公开| WS
    FE -->|环回| BE
    BE -->|内部网络| DB
```

!!! warning "切勿暴露 8000 端口"
    后端在 compose 文件中绑定到 127.0.0.1:8000。将其发布到公共接口会暴露完整的 API 面。请保持绑定不变。

## Docker

安装程序会执行预检查，并在缺失时安装 Docker Engine 与 Docker Compose v2，然后将你的用户加入 `docker` 组。

!!! warning "加入组后请注销重新登录"
    Docker 组成员身份在下次登录时生效。如果你运行安装程序后立即在同一 shell 中调用 `docker ps`，会因权限错误而失败。请注销并重新登录，然后继续。

## 获取源代码

将仓库克隆到名为 `opencyberrange` 的目录中。运行时目录和辅助脚本都假定使用该名称。

```bash
git clone https://github.com/syntaxoverride/opencyberrange.git
cd opencyberrange
```

运行时目录为 `~/opencyberrange`。部署脚本位于仓库根目录下的 `scripts/`。

!!! tip "下一步"
    对于同一局域网内的教室，请前往[本地部署](02_Local_Deployment.md)。对于可从互联网访问的靶场，请前往[云部署](03_Cloud_Deployment.md)。
