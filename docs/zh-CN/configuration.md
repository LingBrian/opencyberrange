# 运行配置与密钥

以[安装时](installation.md)选择的 `OCR_PLATFORM_DIR` 为准：运行目录内的 `.env` 和 `docker-compose.yml` 才是此部署使用的配置。不要把真实 `.env` 拷贝到源码仓库。变更前先制作加密备份，并记录原配置和预期效果。

| 设置 | 核对事项 |
| --- | --- |
| `SERVER_PUBLIC_HOST` | 用户实际访问的主机名或 IP；不是带协议和路径的 URL。证书须覆盖访问名称。 |
| `CORS_ORIGINS` | 按需列出受信任前端的完整来源（协议、域名、非默认端口；多项用逗号分隔）。不要用通配符解决浏览器报错。 |
| `DATABASE_URL`、`POSTGRES_*` | 连接串中的数据库、账号和密码应与数据库一致。不要仅改一个变量来轮换生产凭据。 |
| `SETUP_TOKEN`、`JWT_SECRET` | 前者用于首个管理员初始化。手动生产模板在每次解析 Compose 时都要求它非空，即使已完成初始化，也须保留在受保护的配置中。安装器生成的模板允许在确认管理员可登录后移除令牌；不要在空数据库或恢复期间提前移除。轮换 JWT 签名密钥会使已有登录令牌失效。 |
| `WG_ENCRYPTION_KEY`、`WG_API_KEY` | 前者保护已存 VPN 密钥，丢失后不能靠重新生成来恢复；后者供后端访问宿主机的对等端管理服务。分别保存和限制读取。 |

配置文件默认按 `0600` 创建；核对所有者与备份访问权限。生成的 Compose 只将后端端口绑定到回环，数据库不发布主机端口；不要为排错将它们映射到公网。

默认使用 `sudo docker compose` 管理服务。安装器不会将登录用户加入 `docker` 组，也不会撤销现有组成员资格。对于常规 rootful Docker，能控制守护进程通常等同于拥有宿主机 root 权限；不要为解决访问报错而把套接字设成所有人可写。

修改**后端环境变量**后，从运行目录应用并验证（单纯 `restart` 不会重新读取环境）：

```bash
cd "$OCR_PLATFORM_DIR" || exit 1
sudo docker compose config --quiet && sudo docker compose up -d --no-deps --force-recreate backend
sudo docker compose ps
curl -fsS http://127.0.0.1:8000/health
```

不要公开 `docker compose config` 的展开输出。构建时镜像源的调整与上述运行变量不同，见[镜像配置](mirror-configuration.md)。
