# 测试你的连接

确认隧道可用分为两部分：检查 WireGuard 是否完成握手，以及访问一个真实的靶场目标。平台没有面向学生的测试按钮；平台侧唯一的信号是 VPN 设置页面上的状态标签和实时连接指示器。在启动隧道之后使用本页。

## 前置条件

- 隧道已启动，且 VPN 设置页面状态显示为 **Registered**。参见[连接到 VPN](06_Connecting_to_the_VPN.md)。

## 步骤

1. 检查握手。在 Linux 上：

        sudo wg show

    在 Windows 和 macOS 上，读取 WireGuard 应用中的 **Latest handshake** 字段。

2. 从 Exercises 页面启动一个靶场，以便有一个可访问的实时目标。参见[启动靶场](../02_Student_Guide/04_Launching_a_Lab.md)。

3. 访问靶场目标。Ping 或扫描它在靶场子网上的地址：

        ping 10.100.0.10
        nmap 10.100.0.0/24

    使用你的靶场页面上显示的目标地址。

**你应看到的效果。** `wg show` 会列出一个较近的 **latest handshake** 时间，以及一行带有接收字节数的 **transfer**。ping 会返回回复，扫描会列出靶场目标上的开放端口。

## 测试如何对应连接

下面的流程展示了各项检查所确认的顺序。

```mermaid
flowchart LR
  H[wg show：握手与传输] --> L[启动靶场]
  L --> P[ping 或 nmap 靶场目标]
  P --> R[回复与开放端口]
```

## 预期信号

| 检查 | 健康结果 | 含义 |
| --- | --- | --- |
| 状态标签 | Registered | 平台已知晓你的对等端 |
| `wg show` 握手 | 较近的时间 | 隧道已完成握手 |
| `wg show` 传输 | 接收字节数大于 0 | 流量在双向流动 |
| 对目标 ping 或 nmap | 有回复或开放端口 | 你可以访问正在运行的靶场 |

!!! note
    握手可以在任何靶场运行之前就出现。隧道已连接但没有可达的目标，通常意味着你还没有启动靶场。先从 Exercises 启动一个，然后再扫描。

!!! warning
    你的连通性测试就是上面的命令行检查加上 VPN 页面上的状态标签。没有可点的诊断按钮。

## 如果某项检查失败

- 没有握手或没有传输：参见[VPN 连接问题](../07_Troubleshooting/04_VPN_Connection_Problems.md)。
- 有握手但无法路由到目标：参见[无法访问靶场目标](../07_Troubleshooting/05_Cannot_Reach_Lab_Target.md)。
- 一般 VPN 问题：参见[排查 VPN 问题](08_Troubleshooting_VPN_Issues.md)。
