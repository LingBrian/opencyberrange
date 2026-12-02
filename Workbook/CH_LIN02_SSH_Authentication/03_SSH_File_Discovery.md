# 练习 L2.3：SSH 文件发现

## 开始之前

- 确认到实验环境的 VPN 连接处于活动状态
- 打开一个终端窗口，确保 SSH 客户端可用
- 开始前先完成练习 L2.1 与 L2.2

## 场景

**FinanceCorp** 的渗透测试正在推进。**James Mitchell** 提供了 Web 管理员账户的凭据：`webadmin:WebServer2024#`。James 想了解攻击者通过一个失陷的 Web 管理员账户能够触达哪些敏感数据，尤其是 Web 应用目录中的内容。

## 你的目标

- 使用 SSH 以 `webadmin` 身份登录目标
- 越过主目录，进入 `/var/www/html/`
- 使用 `find` 命令定位敏感的配置文件与备份
- 从应用配置文件中提取数据库凭据
- 发现包含机密的环境变量文件

---

## 背景：主目录之外的文件系统探索

在练习 L2.2 中，你探索了主目录，找到了凭据和 SSH 密钥。但 Linux 系统最有价值的数据往往存放在应用目录、配置路径以及远离任何用户主目录的临时位置。

Web 应用是尤其丰富的目标。典型的 Web 服务器把文件存放在 `/var/www/html/` 下，而这些文件常常包含：

- **配置文件**（`config.php`、`settings.py`）；包含明文口令的数据库连接串
- **环境文件**（`.env`）；API 密钥、机密令牌和服务凭据
- **备份文件**（`.bak`、`.old`、`.tar.gz`）；配置文件的归档版本，有时含有更早的凭据
- **日志文件**：暴露内部路径和数据库查询的应用错误

只把探索范围限制在主目录的渗透测试人员，会错过 Web 服务器上大部分可付诸行动的发现。

## 工具入门：`find` 命令

`find` 命令用于在文件系统中搜索符合指定条件的文件。对渗透测试而言，它是跨整个系统定位敏感文件的首要工具。

**基本语法：**

```bash
find <starting_path> [options] [expression]
```

**关键参数：**

| 参数 | 用途 |
|------|---------|
| `-name` | 按文件名匹配（区分大小写） |
| `-iname` | 按文件名匹配（不区分大小写） |
| `-type f` | 仅匹配普通文件 |
| `-type d` | 仅匹配目录 |
| `-user` | 按文件属主匹配 |
| `2>/dev/null` | 抑制权限拒绝错误 |

`2>/dev/null` 重定向至关重要。没有它，`find` 会为你无法访问的每个目录向终端刷出大量 "Permission denied" 错误，把真正的结果淹没。

---

## 操作步骤

### 步骤 1：启动实验

依次进入 **Exercises**、**Linux**、**Level 2**。找到练习 L2.3，点击 **Launch**，等待状态显示为 **Running**。记录实验面板上显示的**目标 IP**。

### 步骤 2：以 webadmin 身份认证

!!! kali "以 Web 管理员身份认证"
    使用 Web 管理员凭据连接目标。将 `<target_ip>` 替换为实验面板上显示的地址。

    ```bash
    ssh webadmin@<target_ip>
    ```

    出现提示时，输入下方的口令。登录成功后你会进入到目标上的 `webadmin` 主目录。

    ```
    WebServer2024#
    ```

### 步骤 3：进入 Web 应用根目录

先用 `whoami` 确认身份，然后进入 Web 根目录。与上一个实验不同，本次的主要目标位于主目录之外。

!!! target "进入 Web 根目录并列出文件"
    进入存放应用文件的 Web 服务器文档根目录。

    ```
    cd /var/www/html/
    ```

    列出所有文件，包括隐藏文件：

    ```
    ls -la
    ```

    查看输出，重点关注可能保存凭据或敏感数据的文件。

### 步骤 5：搜索配置文件

!!! target "查找并读取配置文件"
    使用 `find` 命令在 Web 目录中定位配置文件。`2>/dev/null` 重定向会抑制权限拒绝带来的干扰输出。

    ```
    find /var/www/html/ -name "config*" \
      -type f 2>/dev/null
    ```

    读取找到的 `config.php`：

    ```
    <?php
    // Database Configuration
    $db_host = "localhost";
    $db_user = "webapp_admin";
    $db_pass = "W3bApp_S3cur3_2024";
    $db_name = "financecorp_webapp";

    // API Configuration
    $api_key = "fc-api-8a3b2c1d4e5f";
    ?>
    ```

    记录找到的每一组凭据和每一个密钥。数据库口令和 API 密钥可复用于其他服务。

### 步骤 6：定位环境文件

!!! target "查找并读取环境文件"
    搜索保存应用机密信息的 `.env` 文件。

    ```
    find /var/www/ -name ".env" \
      -type f 2>/dev/null
    ```

    读取找到的环境文件：

    ```
    cat /var/www/html/.env
    ```

    预期输出：

    ```
    APP_NAME=FinanceCorp Portal
    APP_ENV=production
    APP_KEY=base64:Fc8k3mN7pQ2xR5vB9wY1zA4cE6gH8jL0
    APP_DEBUG=true

    DB_CONNECTION=mysql
    DB_HOST=127.0.0.1
    DB_PORT=3306
    DB_DATABASE=financecorp_portal
    DB_USERNAME=portal_user
    DB_PASSWORD=P0rt4l_Pr0d_2024

    MAIL_HOST=smtp.financecorp.local
    MAIL_USERNAME=noreply@financecorp.local
    MAIL_PASSWORD=M4il_S3rv3r_2024
    ```

    汇总记录数据库和邮件凭据。注意 `APP_DEBUG=true`，这意味着该应用在生产环境中会泄露详细错误信息。

### 步骤 7：发现备份文件

!!! target "查找并读取备份文件"
    更新之后备份文件常常被遗留在原处。搜索常见的备份扩展名。

    ```
    find /var/www/html/ -name "*.bak" -o \
      -name "*.old" -o -name "*.backup" \
      2>/dev/null
    ```

    读取找到的所有备份文件：

    ```
    cat /var/www/html/config.php.bak
    ```

    备份文件常包含较早的凭据，这些凭据可能在其他系统上仍然有效。

### 步骤 8：用 grep 搜索凭据

!!! target "递归 grep 口令字符串"
    使用 `grep` 在所有文件中搜索口令字符串。

    ```
    grep -ri "password" /var/www/html/ \
      2>/dev/null
    ```

    `-r` 参数使搜索递归进行，`-i` 使搜索不区分大小写。每一处匹配都指向另一个值得完整阅读的文件。

### 步骤 9：获取 Flag

!!! target "定位并读取 Flag"
    定位本实验的 Flag。

    ```
    find /var/www/html/ -name "*flag*" \
      -type f 2>/dev/null
    ```

    读取 Flag 文件：

    ```
    cat /var/www/html/flag.txt
    ```

    预期 Flag 格式：`OCR{...}`。记录其值以便提交。

### 记录你的发现

> **Web 应用文件**
>
> | 文件路径 | 内容 |
> |-----------|----------|
> | `/var/www/html/config.php` | __________ |
> | `/var/www/html/.env` | __________ |
> | __________ | __________ |
>
> **发现的凭据**
>
> | 来源 | 用户名 | 口令 | 服务 |
> |--------|----------|----------|---------|
> | config.php | __________ | __________ | __________ |
> | .env (DB) | __________ | __________ | __________ |
> | .env (Mail) | __________ | __________ | __________ |
> | config.php.bak | __________ | __________ | __________ |
>
> **提交方式：** 在练习页面上按你获取到的原样输入 Flag，并保留 `OCR{...}` 外层格式。
>
> **Flag：** `OCR{____________}`

### 步骤 10：记录 Flag

复制 Flag（其格式为 `OCR{...}`），在实验平台的指定字段中提交，以完成练习 L2.3。

!!! target "关闭 SSH 会话"
    运行 `exit` 断开与目标的连接。

    ```
    exit
    ```

---

## 分析题

**1. 为什么在 Web 服务器上，Web 应用目录比主目录具有更高的价值？**

??? note "查看答案"

    Web 应用目录包含支撑应用运行的文件；数据库连接串、API 密钥、邮件服务器凭据和会话密钥。主目录可能包含个人文件和 SSH 密钥，但应用目录持有的是能够访问数据库、第三方服务以及其他服务于全体用户的基础组件的凭据。

**2. 将备份文件（`.bak`、`.old`）留在可通过 Web 访问的目录中会带来什么安全风险？**

??? note "查看答案"

    如果未被明确阻断，备份文件可能被 Web 服务器直接提供下载，从而向任何猜到文件名的人暴露源代码和凭据。较早的备份可能包含从未轮换过的旧凭据，可借此访问当前配置已不再引用的系统。

**3. 生产环境 `.env` 文件中的 `APP_DEBUG=true` 如何加剧凭据泄露风险？**

??? note "查看答案"

    调试模式会让应用显示详细的错误信息，包括堆栈跟踪、数据库查询、文件路径，有时还包括环境变量的完整内容。触发一次错误的攻击者——即使没有 shell 访问权限——也能直接从浏览器中显示的错误页面收集凭据、内部路径和基础设施细节。

---

## 要点

- **文件系统探索必须超出主目录**：`/var/www/html/` 下的 Web 应用目录包含的凭据、API 密钥和配置数据，是 Web 服务器上价值最高的发现
- **`find` 命令对渗透测试不可或缺**：把文件名模式与 `2>/dev/null` 结合使用，可在存在部分访问限制的目录中高效搜索
- **配置文件按设计以明文保存凭据**，因此在任何已认证的文件系统探索中都是首要目标
- **环境文件（`.env`）集中存放机密信息**：单个 `.env` 文件往往在一处同时包含数据库口令、API 密钥、邮件凭据和加密密钥
- **备份文件会在管理员遗忘后长期留存**：带有过时凭据的旧配置仍留在磁盘上，任何已认证用户都可读取
- **对 "password" 等关键词做递归 `grep`** 是一种快速方法，可在成千上万个文件中定位凭据泄露，而无需逐个阅读
