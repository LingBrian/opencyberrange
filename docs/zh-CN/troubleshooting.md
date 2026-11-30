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

不要以 `docker compose down -v`、清理所有卷、重新生成密钥或关闭防火墙作为通用修复。报告问题时附上版本、首条错误、服务状态和时间；先删去令牌、密码、密钥、个人 VPN 配置和可识别用户的信息。
