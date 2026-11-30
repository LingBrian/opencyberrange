# 在专用服务器上安装平台

以下命令从**源码仓库根目录**运行，使用带 systemd 的 Ubuntu/Debian 专用主机。安装器会安装软件包、启动 Docker 与 WireGuard、设置 IP 转发并修改防火墙；不要在承载其他业务的机器上试装。远程操作前保留控制台或其他带外管理通道。

1. 将源码与运行目录分开，例如源码在 `/srv/src/OpenCyberRange`，运行目录选 `/opt/ocr-runtime`。运行目录必须不存在或为空，不能是符号链接；请勿指定仓库、用户主目录或含隐藏文件的目录。先核对宿主机没有同名容器、旧数据卷或占用 Web 端口的服务。
2. 在受信网络执行下列命令。**以后每次运行管理或升级命令都传同一个绝对路径**，避免 sudo 环境或登录用户变化导致脚本选错部署。

   ```bash
   export OCR_PLATFORM_DIR=/opt/ocr-runtime
   sudo env OCR_PLATFORM_DIR="$OCR_PLATFORM_DIR" bash scripts/setup-range-server.sh --install
   ```

3. 根据客户端位置选择局域网或互联网模式。局域网多网卡时，可在安装命令末尾加 `--server-ip <局域网IPv4>`，以客户端实际可达的地址为准。镜像选择见[镜像配置](mirror-configuration.md)。公网部署先用上游访问控制限制访问，只在证书及权限验证完成后开放。
4. 在宿主机执行 `sudo docker compose --project-directory "$OCR_PLATFORM_DIR" ps`，确认 `db` 健康、`backend` 和 `frontend` 均在运行。用受信任的 HTTPS 地址访问 `/setup`，使用安装器在终端显示的初始化令牌建立首个管理员。无交互终端时由管理员在受保护的运行目录 `.env` 中读取 `SETUP_TOKEN`，切勿把它贴到工单。不要从不受信网络通过明文 HTTP 提交令牌或密码。

已有安装请使用[升级流程](upgrade.md)，而非强行清空目录。首次安装中断请先[诊断](troubleshooting.md)。安装后核对[运行配置](configuration.md)和 [WireGuard](wireguard.md)。
