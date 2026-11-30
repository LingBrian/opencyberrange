# 中国大陆镜像配置

安装脚本默认使用 `MIRROR_REGION=cn`，从 `scripts/mirror-config.sh` 解析软件源。可通过 `--mirror global` 或环境变量切换官方源。APT 镜像钩子仅在 Docker 构建时修改**镜像内部**的 `sources.list` 与 deb822 `.sources`，不修改宿主机 APT，也不关闭签名校验。最小化的 Ubuntu 基础镜像没有可用的 CA 证书，故 APT 默认采用镜像站的 HTTP 地址，并继续验证仓库 GPG 签名；已有 CA 信任链的环境可自行配置 HTTPS。Ubuntu x86 和 ports 架构使用不同仓库；Debian、Kali 各保留自己的发行版仓库。Debian 安全更新源保持官方地址。

```bash
# 中国大陆模式（默认）
sudo bash scripts/setup-range-server.sh --install --mirror cn

# 官方模式
sudo bash scripts/setup-range-server.sh --install --mirror global

# 选用 USTC（仅更换项目内部构建仓库，不修改宿主机）
sudo env MIRROR_REGION=cn APT_MIRROR_PROVIDER=ustc bash scripts/setup-range-server.sh --install
```

可覆盖的变量包括 `APT_UBUNTU_MIRROR_URL`、`APT_DEBIAN_MIRROR_URL`、`APT_KALI_MIRROR_URL`、`DOCKER_CE_APT_URL`、`PIP_INDEX_URL` 和 `NPM_CONFIG_REGISTRY`。后端构建会核对 Docker 官方仓库主密钥的完整指纹，再验证仓库签名；不要把代理认证信息写进以上任何 URL。显式传入的镜像 URL 优先于模式，取消显式覆盖才会恢复该模式的默认值。安装器将解析后的值写入部署目录 `.env`。已安装实例若要回退，先备份 `.env`，再将三个发行版 APT URL 清空、设置 `DOCKER_CE_APT_URL=https://download.docker.com/linux/debian`，并设置 `PIP_INDEX_URL=https://pypi.org/simple`、`NPM_CONFIG_REGISTRY=https://registry.npmjs.org`，随后重新构建对应镜像。预构建脚本会按当前环境变量解析镜像源，单独构建示例：

```bash
MIRROR_REGION=cn bash scripts/prebuild-labs.sh --lab windows-1-1-basic-port-scan
```

基础镜像拉取仍由 Docker daemon 负责。此仓库没有写入未经验证的公共 Docker Hub/GHCR 代理。若需使用自己的可信 registry mirror 或 HTTP 代理，请备份 `/etc/docker/daemon.json`，按 Docker 官方说明合并现有配置，再重启 daemon。不要在构建参数中放代理密码，避免进入镜像历史或日志。

### Ubuntu 24.04 宿主机：从备份生成软件源候选

安装器不自动改写宿主机。管理员决定换源时，先将 `/etc/apt/sources.list.d/ubuntu.sources` 备份到源目录以外的受保护位置；在备份副本上运行 `python3 scripts/prepare-ubuntu-sources.py ubuntu.sources.backup ubuntu.candidate.sources --provider tuna`（或 `ustc`）。工具只在新文件中改写识别出的 Noble 官方 URI，区分 `/ubuntu` 和 `/ubuntu-ports`，保留组件与 Signed-By。若该主机仍使用传统 `sources.list`，对其备份运行 `python3 scripts/prepare-ubuntu-sources.py sources.list.backup candidate.list --format list`；保留 `deb-src`、架构限制、签名选项与行尾注释。两种模式均不替换其他发行版、不同代号或第三方源。审核候选与备份之差后，才由授权管理员替换原文件，并用 `sudo apt-get update --error-on=any` 核查所有索引。失败时恢复原备份并重新刷新，不关闭 TLS 或签名验证。

### 离线准备自有 Docker Hub 镜像配置

仅在管理员明确授权后，先在受限目录备份现有 daemon 配置（可能包含代理凭据）。使用下列工具处理**备份副本**，不要把输出路径设为系统配置；如果确认主机从未配置 daemon，可用仅含 `{}` 的输入文件。

```bash
python3 scripts/prepare-registry-mirror.py daemon.backup.json daemon.candidate.json https://mirror.example.org
sudo dockerd --validate --config-file daemon.candidate.json
```

替换示例域名为管理员确认可信的地址。工具保留已有键和镜像顺序，不覆盖现有文件，不访问网络，也不安装配置或重启服务。审核通过后才由管理员在维护窗口应用，并保留原备份供回滚。此设置针对 Docker Hub，不会自动加速 GHCR；不要公开候选文件或含凭据的差异输出。

镜像站说明：[清华 Ubuntu](https://mirrors.tuna.tsinghua.edu.cn/help/ubuntu/)、[Debian](https://mirrors.tuna.tsinghua.edu.cn/help/debian/)、[Kali](https://mirrors.tuna.tsinghua.edu.cn/help/kali/)。
