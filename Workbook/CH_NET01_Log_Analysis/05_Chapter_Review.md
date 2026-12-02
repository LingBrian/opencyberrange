# 第 N1 章：回顾

## 你学到了什么

在四个实验中，你构建了一套完整的防御性日志分析流程：从防火墙日志和一条简单的 `grep` 命令开始，逐步推进到使用 `tshark` 的数据包捕获分析、DNS 异常检测和 SSH 暴力破解识别。网络赛道后续每一章都建立在这些分析技能之上。

## 你经历的进阶路径

```mermaid
graph LR
    A["1.1 防火墙日志"] --> B["1.2 数据包捕获"]
    B --> C["1.3 DNS 日志"]
    C --> D["1.4 认证日志"]
    style A fill:#4a90d9,color:#fff
    style D fill:#6aaa64,color:#fff
```

| 实验 | 你分析了什么 | 你检测到了什么 |
|-----|-------------------|-------------------|
| 1.1 | 防火墙日志 | 来自外部 IP 的端口扫描 |
| 1.2 | PCAP（HTTP 流量） | HTTP POST 中的明文凭据 |
| 1.3 | DNS 查询日志 | 恶意软件 C2 通信与数据外传 |
| 1.4 | SSH 认证日志 | 暴力破解登录攻击 |

## 自我评估

请先回答每个问题，再查看本页底部的答案。

1. 哪个 Unix 命令管道可以统计某一列中每个唯一值出现的次数，并按频率排序？

2. 你在防火墙日志中看到来自同一个 IP 的 80 条 DENY 记录，第二高的计数是 12。正在发生什么？

3. 哪个 `tshark` 显示过滤器只显示 HTTP POST 请求？

4. 一份 DNS 日志显示某台工作站向 `random-hex.suspicious.tk` 发起了 45 次查询。这说明了哪两件事？

5. 在 SSH 认证日志中，"Failed password for admin" 与 "Failed password for invalid user admin" 有什么区别？

6. 你发现来自某个外部 IP 的 60 次 SSH 登录失败。你接下来首先要检查什么？

## 命令速查表

| 命令 | 作用 |
|---------|--------------|
| `curl http://<target_ip>/file -o file` | 从目标下载文件 |
| `grep "pattern" file` | 显示匹配某个模式的行 |
| `grep -v '^#' file` | 排除注释行 |
| `grep -oE "regex" file` | 仅提取匹配的部分 |
| `awk '{print $N}' file` | 从每行提取第 N 列 |
| `cut -d':' -f1` | 按分隔符拆分，取第 1 个字段 |
| `sort \| uniq -c \| sort -rn` | 统计唯一值的数量，按频率排序 |
| `wc -l` | 统计行数 |
| `tshark -r file.pcap` | 读取并显示 PCAP 文件 |
| `tshark -r file.pcap -Y "filter"` | 应用显示过滤器 |
| `tshark -r file.pcap -T fields -e field.name` | 提取特定字段 |
| `tshark -r file.pcap -q -z io,phs` | 显示协议分层统计 |
| `tshark -r file.pcap -q -z follow,tcp,ascii,N` | 跟踪 TCP 流 N |
| `tshark -r file.pcap -V` | 详细数据包解码 |

## 融会贯通：接下来学什么

第 N1 章教会你在事后分析日志：阅读防火墙日志、数据包捕获、DNS 日志和认证日志，从中寻找攻击证据。第 N2 章（PCAP 取证）会带你更深入地进入数据包分析。你将通过 SSH 登录分析员工作站，处理更大的、长达数小时的捕获文件，并使用 `tshark` 调查复杂的特定协议攻击，包括 FTP 凭据窃取、邮件外传、会话劫持、DNS 隧道数据提取，以及一条完整的多阶段攻击链。

---

## 自我评估答案

1. `sort | uniq -c | sort -rn`：sort 把相同的行归到一起，`uniq -c` 统计每组数量，`sort -rn` 按计数排序（最高在前）。

2. 一次端口扫描。拥有 80 次尝试的那个 IP 正在探测大量不同的目标端口。相对于正常流量（6-12）的高计数，以及全部为 DENY 这一事实，共同确认了未授权侦察。

3. `tshark -r capture.pcap -Y 'http.request.method == "POST"'`

4. 两件事：(1) 恶意软件 C2 通信；该工作站已被感染，正在向攻击者控制的域名报到；(2) 数据外传；随机十六进制子域名编码了通过 DNS 偷运出去的被盗数据。

5. "Failed password for admin" 表示用户名 "admin" 在系统上存在，但密码错误。"Failed password for invalid user admin" 表示用户名 "admin" 根本不存在。这两条消息的区别会告诉攻击者哪些用户名是有效的。

6. 检查来自该 IP 的登录是否有任何一次成功（`grep "SUSPICIOUS_IP" auth.log | grep "Accepted"`）。如果你发现被接受的登录，攻击者就已经获得访问权，事件远比一次失败的暴力破解尝试严重得多。