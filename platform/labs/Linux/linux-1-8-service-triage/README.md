# Linux 1.8：服务排查

**巩固练习（无逐步指导）｜第 1 周｜初级｜约 40 分钟**

## 场景概述

本练习用于巩固第 1 周的信息收集技能。模拟 DMZ 中有三台主机：两台是运行常见服务的诱饵，一台是真正的 Vanguard Logistics 生产服务器。学员需扫描全部三台主机，结合服务标识和网页内容识别真正目标，再与其服务交互，提取由三部分组成的 Flag。

## 主机

| 主机 | IP 偏移量 | 角色 | 服务 |
|------|-----------|------|------|
| target-alpha | 14 | 诱饵 | nginx（建设中）、SSH |
| target-bravo | 29 | 诱饵 | Apache（403 Forbidden）、FTP |
| target-charlie | 43 | 目标 | nginx、FTP、自定义服务（9999 端口） |

## 练习技能

- 使用 nmap 扫描多台主机。
- 检测服务版本并分析服务标识。
- 区分真实目标与诱饵。
- 与 HTTP、FTP 和自定义协议交互。
- 组合多个片段，形成 Flag。

## Flag

格式：`OCR{token1_token2_token3}`。三个令牌分别来自 target-charlie 的网页、FTP 服务器和自定义服务。
