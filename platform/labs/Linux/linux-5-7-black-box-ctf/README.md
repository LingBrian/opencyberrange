# 第 15 周：黑盒 CTF

## Titan Global Industries：黑盒评估

- **难度：** 高级
- **类别：** 评估
- **时长：** 120 分钟
- **Flag 格式：** `OCR{...}`

## 场景概述

这是一项黑盒夺旗练习。学员不会获得场景简报、凭据或文档。评估范围内有四台服务器，每台包含一个 Flag 片段。学员需串联 SQL 注入、凭据跳转、权限提升和流量分析，取得四个片段并拼出完整 Flag。

## 考查技能

- 基于 UNION 的 SQL 注入。
- Web 源码分析。
- SSH 凭据发现与横向移动。
- 利用 SUID 程序提升权限。
- 网络流量（PCAP）分析。
- 串联多台主机的攻击路径。

## 环境

| 主机 | IP 偏移量 | 服务 |
|------|-----------|------|
| server-alpha | 11 | HTTP（Flask） |
| server-bravo | 27 | HTTP、SSH |
| server-charlie | 41 | SSH |
| server-delta | 55 | SSH |

## 教师说明

- 提示分别在第 30、50、70 分钟解锁，间隔符合评估练习的要求。
- 学员应先使用 nmap 进行网络信息收集，发现所有主机。
- 线索顺序为 alpha → bravo → charlie → delta。
- 每台服务器恰好提供一个 Flag 片段。
- 片段必须按 alpha、bravo、charlie、delta 的顺序组合。
