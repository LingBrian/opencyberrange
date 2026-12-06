# 管理 VPN 对等端

VPN Peers 视图显示平台已知的每一个 WireGuard 对等端、哪些用户已注册、哪些未注册，以及每个对等端配置的健康状况。你可以用它为没有对等端的用户注册、修复损坏或重复的对等端，并移除不再属于平台的对等端。

## 前置条件

- 一个已登录管理员面板的[管理员账户](../01_Getting_Started/05_Logging_In.md)。

## 步骤

1. 在左侧边栏中点击 **Monitoring** 打开 `/admin?tab=monitoring`。
2. 点击 **VPN Peers** 子标签页。**VPN Peer Management** 面板会加载。
3. 查看两张统计卡片：**Registered on VPN Server** 和 **Not Registered**。
4. 注册缺失的对等端：在 **Unregistered Users** 列表中，点击某个用户旁边的 **Register**。平台会注册该用户的对等端。
5. 检查 **Active VPN Peers** 表格。每一行显示用户、分配的 IP、健康徽章、最近一次握手以及流量总计。
6. 使用 **Repair** 或 **Remove** 操作对某个对等端行执行处理。

**你应该看到：**执行 Register 后已注册数上升，并且该对等端的行会带着健康徽章出现在 Active VPN Peers 表格中。

<figure markdown>

![VPN Peers 子标签页显示带健康徽章的对等端表格](img/admin-vpn-peers.png)

<figcaption>VPN Peers 子标签页列出已注册和未注册用户，以及一个带健康徽章和操作的 Active VPN Peers 表格。</figcaption>
</figure>

健康徽章告诉你对等端出了什么问题：

| 徽章 | 含义 | 操作 |
| --- | --- | --- |
| OK | 对等端配置正确 | 无 |
| No allowed_ips | 对等端没有路由地址 | Repair |
| Duplicate | 有多个对等端声称同一个 IP | Repair |
| Orphan | 对等端存在于服务器上但没有数据库记录 | Remove |

!!! note "Repair 会移除冲突并重新注册"
    点击 **Repair** 会移除该用户的冲突对等端，并根据数据库记录重新注册一个干净的对等端。

!!! warning "Labs Server 对等端是特殊的"
    标记为 **Labs Server** 的行是平台自身的对等端。它不带 Repair 或 Remove 操作，必须保持原位。

!!! note "重复 IP 来自地址分配器"
    Duplicate 徽章表示两个对等端被分配了同一个地址。Repair 会清除冲突，并根据数据库重新注册受影响的用户。

VPN Peers 视图是 Monitoring 的子标签页；旧的 `?tab=vpn` 链接仍会解析到这里。要一次性校正整个对等端集合，参见[同步 VPN 配置](17_Syncing_VPN_Configurations.md)。关于学生侧的连接问题，参见 [VPN 连接问题](../07_Troubleshooting/04_VPN_Connection_Problems.md)。
