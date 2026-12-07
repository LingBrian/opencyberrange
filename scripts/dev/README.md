# 开发运维小工具（scripts/dev）

这些脚本是翻译/部署过程中在**靶场主机上单独重建某一个 wiki 站点**、以及**同步题库**用的，不是交付链路的一部分。正式部署仍用：

- `platform/scripts/deploy-wiki.sh`（按 `wikis.yaml` 一次性重建全部 wiki 站点并重打前端镜像）
- `scripts/setup-range-server.sh` / `scripts/deploy-updates.sh`（整机安装与升级）

与正式脚本的区别：这里的工具一次只处理**一个**站点，适合“改了 3 页手册，想立刻在页面上看到”的循环；它们不做数据库迁移、不校验 wiki 覆盖，也不碰其它服务。

## 主机地址一律走环境变量

脚本里没有写死的地址，用之前先导出目标：

```bash
export OCR_TARGET=root@<host>
```

| 变量 | 默认值 | 含义 |
|---|---|---|
| `OCR_TARGET` | 无（必填） | ssh 目标，如 `root@<host>` |
| `OCR_SSH` / `OCR_SSH_ARGS` | `ssh` / `-o BatchMode=yes` | ssh 客户端与附加参数 |
| `OCR_WIKI_SRC` | `/opt/ocr-src` | 主机上仓库检出目录（mkdocs 源与 `mkdocs-*.yml`） |
| `OCR_LAB_SRC` | `/opt/ocr-src` | 同上，`sync_labs.py` 用它做 `platform/labs` 的落点 |
| `OCR_RUNTIME` | `/opt/ocr-runtime` | `docker-compose.yml` 所在目录 |
| `OCR_WIKI_OUT` | `$OCR_RUNTIME/frontend/wiki` | 打进前端镜像的 wiki 目录树 |
| `OCR_MKDOCS` | `/opt/ocr-wiki-venv/bin/mkdocs` | 主机 venv 里的 mkdocs |

## deploy_site.py

站点清单直接读 `wikis.yaml`，路由与 `deploy-wiki.sh` 一致：`tracks` → `/wiki/range/<slug>/`，`reference` → `/wiki/reference/<slug>/`。构建输出用 `--site-dir .site-<slug>` 指定，因此不依赖各 mkdocs 配置里的 `site_dir`。

```bash
python scripts/dev/deploy_site.py --list                       # 有哪些 slug、各自的配置与 docs 目录
python scripts/dev/deploy_site.py --site manual --dry-run      # 只打印计划，不连主机
python scripts/dev/deploy_site.py --site manual                # 全量同步 Manual-Lite + 配置 → 构建 → 重打前端镜像
python scripts/dev/deploy_site.py --site netfor --files Workbook/CH_NET02_PCAP_Forensics/03_HTTP_Session_Hijacking.md
python scripts/dev/deploy_site.py --site linpt --skip-image    # 只构建，不换镜像
```

`--files` 逐个推送并核对主机回传的 sha256；不带 `--files` 时把 `docs_dir` 与 `mkdocs-*.yml` 打 tar 一次性解开。

最后一个 `curl` 探测的是 `/` 与站点 URL。学生站点有 `auth_request` 网关，未带 `wiki_auth` Cookie 时站点 URL 返回 302 属正常，只能说明路由匹配；**内容是否正确要登录后用浏览器看，或直接在主机上读构建产物**。

## sync_labs.py

把 `platform/labs` 同步到主机，`--discover` 顺带在 backend 容器里跑 `discover_labs.py`：

```bash
python scripts/dev/sync_labs.py --dry-run
python scripts/dev/sync_labs.py --discover
```

**注意**：后端把题库目录只读挂载为 `/labs`，所以改了 `lab.yaml` 只同步不导入，接口返回的仍是旧文案——必须 `--discover` 才会更新数据库中的名称、场景与提示。

## verify_scenario_i18n.py

按顶层字段白名单核对某次本地化改动，防止“译正文时顺手改了 flag 或判题”：

```bash
python scripts/dev/verify_scenario_i18n.py                                   # 对比 HEAD，键白名单 scenario
python scripts/dev/verify_scenario_i18n.py --ref 6a8afe9 --keys scenario,hints
python scripts/dev/verify_scenario_i18n.py --tracks Windows
```

输出 `changed` 与 `problems`；有问题时退出码为 1。`--keys` 只列本次允许改动的字段，其余字段任何差异都算问题。

场景的语言断言（原文无中文、译文有中文、译文不是残段）只在白名单含 `scenario`/`scenario_brief` 时执行，且假定 `--ref` 指向**翻译之前**的提交；对着已翻译的 HEAD 跑会报“source scenario was already Chinese”，那是预期行为，不代表回归。

## lab_i18n_stats.py

统计每个赛道还有多少条场景/提示不含中文，以及涉及多少字符：

```bash
python scripts/dev/lab_i18n_stats.py
python scripts/dev/lab_i18n_stats.py --track Windows --no-hints
```

两个脚本都只读仓库，不连网、不改文件。
