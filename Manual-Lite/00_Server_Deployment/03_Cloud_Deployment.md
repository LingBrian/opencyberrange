# 云部署

你在一个可从互联网访问的主机上安装 OpenCyberRange，让学生可从任意位置连接。安装使用与本地部署相同的脚本，但你选择互联网场景、在提供商防火墙中开放端口，并选择一种 TLS 策略。

!!! note "尚未在云提供商上验证"
    这些步骤与本地部署使用相同的安装程序，
    而本地路径已经过端到端运行验证。云安装尚未验证，因此请预期
    需要按你的提供商调整防火墙规则和 VPN 端点。

## 前置条件

- 一台满足[前置条件与规模规划](01_Prerequisites.md)的已规划主机。
- 已将仓库克隆到 `~/opencyberrange`。
- 主机上的 root 或 `sudo` 权限。
- 对提供商防火墙或安全组的访问权限。

## 步骤

1. 在仓库根目录下，以 root 身份运行主安装程序：

   ```bash
   sudo bash scripts/setup-range-server.sh --install
   ```

2. 当脚本提示部署场景时，选择选项 2，**通过互联网 / 云**。

3. 在提供商防火墙或安全组中开放以下端口：

   | 端口 | 协议 | 用途 |
   |------|----------|---------|
   | 443 | TCP | 前端 HTTPS |
   | 51820 | UDP | WireGuard VPN |
   | 5555 | TCP | 通过 WebSocket 承载 VPN 的 WSTunnel 回退方案 |

4. 安装程序通过一条回退链探测服务器的公网 IP，以确定 WireGuard 端点，该链最终以 `curl ifconfig.me` 结尾。探测到的端点会写入学生下载的 VPN 配置。

5. 按下方的决策流程选择一种 TLS 策略，然后完成安装。

**你应看到：** 验证阶段报告各容器正在运行，浏览你的公共主机名即可加载首次运行的安装向导。按[安装后配置](04_Post_Installation.md)所述完成它。

## 选择 TLS 策略

下图展示为云靶场终止 TLS 的三种受支持方式。

```mermaid
flowchart TD
    Start[学生将如何访问 HTTPS]
    Start -->|公共域名，隐藏源站 IP| CF[Cloudflare Tunnel]
    Start -->|公共域名，直连| LE[Lets Encrypt Certbot]
    Start -->|仅 IP，无域名| SS[自签名证书]
    CF --> CFnote[隧道终止 TLS，前端保持 HTTP]
    LE --> LEnote[Certbot 签发证书，前端使用 SSL 配置]
    SS --> SSnote[浏览器警告，手动接受]
```

### 选项 A：Cloudflare Tunnel（推荐）

运行 `cloudflared`，通过 Cloudflare Tunnel 发布前端。隧道终止 TLS，因此前端在其后保持仅 HTTP。主机上只需直接暴露 51820/UDP 和 5555/TCP。

!!! warning "Cloudflare Tunnel 无法代理 UDP"
    隧道承载的是 HTTP，而不是 WireGuard 的 UDP。51820/UDP 端口必须保持主机上可直接访问，否则学生会回退到 5555/TCP 上的 WSTunnel。请据此规划安全组。

### 选项 B：使用 Let's Encrypt 与 Certbot

为指向该主机的公共域名用 Certbot 签发证书。证书就位后，前端入口即提供 SSL 配置。

### 选项 C：自签名

对于没有域名的纯 IP 主机，自签名路径与[本地部署](02_Local_Deployment.md)相同，会出现预期的浏览器警告。

## 面向受限网络的 WSTunnel

有些学生网络完全屏蔽 UDP。WSTunnel 将 VPN 封装在 5555/TCP 上的 WebSocket 中。安装程序通过 `scripts/setup-wstunnel.sh` 进行设置，并启用 `ocr-wstunnel.service` systemd 单元。无法访问 51820/UDP 的学生使用 [VPN 概览](../05_VPN_Setup_Guide/01_VPN_Overview.md)中所述的 WSTunnel 路径。

## 云拓扑

下图展示远程学生通过隧道访问前端，而 VPN 流量走直接的 UDP 路径。

```mermaid
flowchart LR
    Student[远程学生]
    Edge[Cloudflare 边缘]
    subgraph Host[云主机]
        FE[前端 HTTP]
        WG[WireGuard 51820 UDP]
        WS[WSTunnel 5555 TCP]
        Labs[靶场容器 10.100.x]
    end
    Student -->|HTTPS| Edge --> FE
    Student -. VPN UDP .-> WG
    Student -. 通过 WebSocket 的 VPN .-> WS
    WG --> Labs
    WS --> Labs
```

## 注意事项

!!! tip "任何支持 Docker 的云虚拟机都可胜任"
    每个靶场都作为 Docker 容器运行，因此标准的共享 CPU 云虚拟机完全够用。你不需要嵌套虚拟化、`/dev/kvm`，也不需要裸金属主机。

!!! warning "端点为空会导致 VPN 下载失败"
    如果探测到的 WireGuard 服务器端点或公钥为空，安装程序会打印明确警告，学生将无法下载可用的 VPN 配置。上课前请确认端点已正确解析。参见 [VPN 连接问题](../07_Troubleshooting/04_VPN_Connection_Problems.md)。
