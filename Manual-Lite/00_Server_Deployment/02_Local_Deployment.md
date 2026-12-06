# 本地部署

你在单一局域网中为一间教室安装 OpenCyberRange，所有学生都在同一子网内访问服务器。安装只需一个脚本：它开场询问部署场景，运行过程中再提几个问题，最终生成一张自签名 TLS 证书，前端会自动接入该证书。

## 前置条件

- 一台满足[前置条件与规模规划](01_Prerequisites.md)的已规划主机。
- 已将仓库克隆到 `~/opencyberrange`。
- 主机上的 root 或 `sudo` 权限。

## 步骤

1. 在仓库根目录下，以 root 身份运行主安装程序：

   ```bash
   sudo bash scripts/setup-range-server.sh --install
   ```

   !!! warning "以普通登录用户身份配合 sudo 运行，切勿在 root shell 中运行"
       请以普通登录用户身份，从你家目录中的克隆副本用 `sudo` 运行安装程序，完全如上所示。不要在 root shell（`sudo su` 或 `su -`）中运行：平台安装程序拒绝直接以 root 运行，并提示你改用 `sudo bash`，因此它会安装到你的家目录而不是 `/root`。

2. 当脚本提示部署场景时，选择选项 1，**仅本地网络**。该选择设定部署模式，并选用自签名证书路径，而不是公共 TLS 流程。

   !!! note "一个脚本，两种靶场"
       同一个脚本既能安装本地靶场，也能安装互联网靶场。部署场景只是该脚本内部的一个选择，而不是单独的安装程序。它是若干提示中的第一个，其余提示会在运行稍后出现（见第 3 步）。

3. 让各阶段依次运行，并在中途再回答两个提示。脚本会安装软件包、启用 IP 转发、配置 WireGuard、安装 Peer Manager API、应用 VPN 防火墙规则、在主机防火墙（ufw）启用时开放所需端口，并安装平台（Docker 容器、数据库和管理员）。随后它会询问是否将靶场发现并写入数据库（默认是），以及是否现在预构建靶场镜像（默认否，因为可能需要 10 到 60 分钟甚至更久）。回答之后它会运行验证。

4. 本地路径会生成一张自签名证书。安装程序会写入 `platform/certs/selfsigned.crt` 和 `platform/certs/selfsigned.key`。前端入口在启动时检测到这两个文件，就会切换到 SSL 的 nginx 配置。如果不存在证书，前端则以纯 HTTP 提供服务。

5. 如果你手动生成或替换证书，请重启前端，以便入口检测到它：

   ```bash
   cd ~/opencyberrange && docker compose up -d frontend
   ```

6. 从局域网内的一台学生机器上，浏览 `https://<server-ip>/`。首次运行的安装向导会加载。

**你应看到：** 浏览器会就自签名证书发出警告，你接受它，平台随即重定向到安装向导。按[安装后配置](04_Post_Installation.md)所述完成该向导。

## 局域网拓扑

下图展示同一子网内的学生通过 HTTPS 和 WireGuard 访问服务器，靶场容器位于内部的 10.100.x 网段。

```mermaid
flowchart LR
    subgraph LAN[教室子网]
        S1[学生 1]
        S2[学生 2]
        S3[学生 3]
    end
    subgraph Server[靶场服务器]
        FE[前端 443]
        WGsrv[WireGuard 51820 UDP]
        Labs[靶场容器 10.100.x]
    end
    S1 --> FE
    S2 --> FE
    S3 --> FE
    S1 -. VPN .-> WGsrv
    S2 -. VPN .-> WGsrv
    S3 -. VPN .-> WGsrv
    WGsrv --> Labs
```

## 注意事项

!!! warning "自签名证书的 SAN 必须匹配"
    现代浏览器会拒绝只有 Common Name 的证书。证书生成器会构建 Subject Alternative Name，因此要确保学生实际输入的 IP 地址或主机名已包含在内。SAN 不匹配会产生硬性 TLS 错误，而不只是警告。

!!! warning "出现自签名警告是预期现象"
    在局域网安装中，学生会看到浏览器证书警告。告诉他们接受即可。该警告对自签名 TLS 来说是正常的，并不表示安装失败。

如果平台无法加载或 VPN 下载失败，请参见[靶场启动失败](../07_Troubleshooting/03_Lab_Fails_to_Start.md)和 [VPN 连接问题](../07_Troubleshooting/04_VPN_Connection_Problems.md)。
