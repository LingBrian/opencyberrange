# 在 Linux 上安装 WireGuard

在 Linux 上，你安装一次 WireGuard，放置好配置文件，然后从终端启动隧道。VPN 设置页面的 Linux Setup Instructions 面板会显示这些相同的步骤，每条命令都有一个复制按钮。按照本页操作来设置命令行隧道。

## 前置条件

- 已下载配置文件 `ocr-vpn.conf`。参见[下载 VPN 配置](02_Downloading_Your_VPN_Config.md)。
- 一个在你的机器上具有 sudo 权限的终端。

## 步骤

1. 安装 WireGuard。在 Debian、Ubuntu 和 Kali 上：

        sudo apt update && sudo apt install wireguard -y

    WireGuard 是你唯一需要手动安装的东西。隧道所需的其他所有组件都会在你首次连接时自行安装。

    在 Fedora 或 RHEL 上使用 `sudo dnf install wireguard-tools`。在 Arch 上使用 `sudo pacman -S wireguard-tools`。

2. 将下载的配置移入 WireGuard 的目录并锁定其权限：

        sudo mv ~/Downloads/ocr-vpn.conf /etc/wireguard/ && sudo chmod 600 /etc/wireguard/ocr-vpn.conf

    隧道名称来自文件名，因此文件必须保持命名为 `ocr-vpn.conf` 并位于 `/etc/wireguard/`。

3. 启动隧道：

        sudo wg-quick up ocr-vpn

    首次连接可能会多花几秒钟，因为网络组件会自行安装。

**你应看到的效果。** `wg-quick up` 命令会打印接口和路由设置，类似于：

    [#] ip link add ocr-vpn type wireguard
    [#] wg setconf ocr-vpn /dev/fd/63
    [#] ip -4 address add 10.0.0.X/24 dev ocr-vpn
    [#] ip link set mtu ... up dev ocr-vpn
    [#] ip -4 route add 10.100.0.0/14 dev ocr-vpn

`10.0.0.X` 地址是你自己的 VPN IP。路由行显示隧道所承载的靶场子网。

<figure markdown>

![VPN 设置页面，Linux Setup Instructions 面板已展开](img/vpn-linux.png)

<figcaption>VPN 设置页面包含相同的 Linux 步骤，每条命令都有一个复制按钮。</figcaption>
</figure>

## 隧道路由的子网

该配置采用分离隧道：它只为下面的靶场网络添加路由，让你的正常互联网流量留在常规连接上。

| 子网 | 用途 |
| --- | --- |
| 10.100.0.0/14 | 靶场目标网络 |
| 10.104.0.0/13 | 靶场目标网络 |
| 10.112.0.0/12 | 靶场目标网络 |
| 10.128.0.0/9 | 靶场目标网络 |

## 断开连接

完成靶场后，关闭隧道：

    sudo wg-quick down ocr-vpn

该命令会停止 VPN 并清理隧道。

!!! note
    每条命令都需要 sudo。没有它，WireGuard 无法创建网络接口。

!!! tip
    如果某条命令失败，请参见[排查 VPN 问题](08_Troubleshooting_VPN_Issues.md)中的症状与修复表。

## 下一步

验证隧道并访问靶场：[连接到 VPN](06_Connecting_to_the_VPN.md)和[测试你的连接](07_Testing_Your_Connection.md)。
