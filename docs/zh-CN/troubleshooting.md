# 故障排查：先定位，再变更

从源码根目录运行状态检查；路径换成此次部署实际使用的绝对路径：

```bash
export OCR_PLATFORM_DIR=/opt/ocr-runtime
sudo env OCR_PLATFORM_DIR="$OCR_PLATFORM_DIR" bash scripts/setup-range-server.sh --status
cd "$OCR_PLATFORM_DIR" || exit 1
sudo docker compose config --quiet
sudo docker compose ps -a
sudo docker compose logs --tail=50 db backend frontend
```

| 现象 | 检查与处理 |
| --- | --- |
| 提示全新安装需要空目录 | 先核对目标路径（含隐藏文件）。新部署选独立空目录；已有部署保留密钥和卷。不要为了通过检查删除文件。 |
| 安装中断，已有 Compose 文件 | 文件存在不等于服务健康。查看上述状态与最早的错误；确认配置、磁盘余量、镜像下载及 80/443 端口占用，排除原因后从原运行目录用 `sudo docker compose up -d --wait` 按原配置启动。 |
| Web 打不开或返回 502 | 在宿主机测试 `curl -fsS http://127.0.0.1:8000/health`。若成功，检查前端日志、域名解析与 TLS 证书；若失败，先看 `db` 健康与 `backend` 日志。不要公开 8000 端口。 |
| 浏览器报跨域错误 | 比较浏览器实际来源与 `CORS_ORIGINS` 的协议、主机和端口，按[配置指南](configuration.md)重建后端。 |
| VPN 无法下载或连接 | 分清配置生成、UDP 可达性与实际握手三个环节，参见 [WireGuard 检查顺序](wireguard.md)。 |
| 升级在数据库备份处停止 | 让原数据库恢复健康、检查磁盘及目录权限，确认运行路径后重新升级。未完成的 `.partial` 不是备份。见[升级指南](upgrade.md)。 |

## 自签名 HTTPS：区分证书、服务和客户端信任

在运行目录执行下列只读检查；示例只读取**公开证书**，不会打印私钥：

```bash
sudo openssl x509 -in certs/selfsigned.crt -noout -dates -sha256 -fingerprint -ext subjectAltName
sudo curl --noproxy '*' --cacert certs/selfsigned.crt --connect-timeout 3 --max-time 8 -fsS -o /dev/null https://127.0.0.1/
```

- 第一条失败：先核对证书路径、权限和格式。若仅有证书或仅有私钥，前端会拒绝降级到 HTTP。请从受保护备份恢复匹配的一对，不要覆盖幸存的文件，也不要将私钥发送给客户端。
- 第二条失败：`Connection refused` 通常表示 443 未监听；证书验证错误则应检查有效期、服务器时间、SAN 及前端实际加载的证书。在计划内更换完整证书后，在运行目录用 `sudo docker compose up -d --no-deps --force-recreate frontend` 重新加载，再次验证。
- 本机验证成功、客户端仍告警：用客户端**实际访问的主机名或 IP** 对照 SAN。通过独立可信通道核对 SHA-256 指纹，并按客户端策略信任公开证书；不要以 `curl -k` 或点击忽略告警作为验收通过。若由外部反向代理终止 TLS，应检查代理实际提供的证书，本机自签名证书不代表外部入口。

不要以 `docker compose down -v`、清理所有卷、重新生成密钥或关闭防火墙作为通用修复。报告问题时附上版本、首条错误、服务状态和时间；先删去令牌、密码、密钥、个人 VPN 配置和可识别用户的信息。
