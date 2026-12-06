# 同步 VPN 配置

同步会将运行中的 WireGuard 对等端管理器与平台数据库进行校正，使每个已注册用户都有匹配的服务器对等端，并清除陈旧条目。当注册信息与服务器出现偏差时，你同步整个对等端集合；当某个学生的 VPN 已配置但未连接时，你重新同步单个会话。

## 前置条件

- 一个已登录管理员面板的[管理员账户](../01_Getting_Started/05_Logging_In.md)。

## 同步所有对等端

1. 在左侧边栏中点击 **Monitoring** 打开 `/admin?tab=monitoring`。
2. 点击 **VPN Peers** 子标签页。
3. 在面板顶部点击 **Sync All Peers**。运行期间该按钮会显示加载动画并显示 **Syncing...**。
4. 同步完成后，检查 Active VPN Peers 表格和已注册计数。

**你应该看到：**按钮恢复为 **Sync All Peers**，对等端表格反映校正后的状态，健康徽章已解决。

<figure markdown>

![带有 Sync All Peers 按钮的 VPN Peers 子标签页](img/admin-vpn-peers.png)

<figcaption>Sync All Peers 会为每个用户将 WireGuard 对等端管理器与数据库进行校正。</figcaption>
</figure>

## 重新同步单个会话

对于 VPN 有配置但未连接的单个学生，你不需要完整同步：

1. 在 **Monitoring** 下打开 **Sessions** 子标签页。
2. 找到该学生的会话卡片。当 VPN 徽章显示 Disconnected 且存在配置时，卡片会显示 **Re-sync VPN** 按钮。
3. 点击 **Re-sync VPN**。平台会重新注册该学生的对等端。

两条同步途径覆盖的范围不同。

```mermaid
flowchart TD
  A[VPN 配置偏差] --> B{范围}
  B -->|所有用户| C[在 VPN 子标签页执行 Sync All Peers]
  B -->|单个学生| D[在会话卡片上执行 Re-sync VPN]
  C --> E[对等端管理器与数据库一致]
  D --> E
```

!!! note "防火墙规则会自动重新应用"
    后端在启动时会自动重新应用所有防火墙规则，因此同步只处理对等端，你无需单独运行修复规则的步骤。

!!! tip "批量注册之后要同步"
    在注册大量用户后运行 Sync All Peers，以便一次让服务器对等端集合与数据库匹配。

关于单个对等端的修复和移除，参见[管理 VPN 对等端](16_Managing_VPN_Peers.md)。关于学生侧问题，参见 [VPN 连接问题](../07_Troubleshooting/04_VPN_Connection_Problems.md)。
