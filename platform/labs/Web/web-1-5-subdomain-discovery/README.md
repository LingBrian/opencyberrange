# 靶场 1.5：子域名发现（模拟环境）

## ⚠️ 靶场环境须知

**本靶场在没有实际 DNS 基础设施的环境中模拟子域名发现。**

### 关键限制

1. **没有 DNS 服务**：本靶场没有可用的 DNS 服务器。`dnsrecon`、`gobuster dns` 等依赖 DNS 的枚举工具无法发挥作用。

2. **必须手动配置 `/etc/hosts`**：先将子域名及其 IP 地址写入 `/etc/hosts`，才能通过名称访问。这与真实环境中的子域名发现流程不同。

3. **基于 IP 的发现**：本靶场需要直接测试 IP 地址，再手动将发现的地址映射到 `/etc/hosts` 中的主机名。

4. **模拟练习**：本靶场教授子域名发现的概念，但操作方式是为无 DNS 环境设计的模拟流程。

---

## 学习目标

- 理解子域名枚举的基本概念
- 了解真实环境中的子域名发现流程
- 使用 HTTP 方法练习模拟子域名发现
- 根据 IP 地址枚举服务并手动建立主机名映射
- 通过 HTTP 响应识别不同子域名
- 获取 Flag

---

## 第一部分：真实环境中的子域名发现

### 什么是子域名发现？

子域名发现是寻找目标域名下各个子域名的过程。真实环境中常用的方法包括：

- **DNS 枚举**：查询 DNS 服务器中的子域名记录
- **证书透明度日志**：检索公开的证书记录
- **搜索引擎**：使用搜索语法和专用工具
- **字典枚举**：向 DNS 服务器查询常见子域名
- **被动 DNS**：分析历史 DNS 数据

### 为什么要发现子域名？

子域名可能：
- 承载不同的应用或服务
- 采用与主站不同的安全配置
- 包含敏感信息
- 扩大攻击面
- 被运维人员遗忘，或比主站防护更弱

### 常见子域名

- `admin.example.com`：管理面板
- `api.example.com`：API 端点
- `dev.example.com`：开发环境
- `test.example.com`：测试环境
- `staging.example.com`：预发布环境
- `www.example.com`：主站
- `mail.example.com`：邮件服务器
- `ftp.example.com`：文件传输服务器

### 真实环境中的工具（仅供参考）

真实环境中可以使用以下工具；其中部分工具依赖 DNS 查询：

- **dnsrecon**：查询 DNS 服务器的枚举工具
- **gobuster dns**：DNS 字典枚举工具
- **sublist3r**：利用搜索引擎进行被动枚举
- **amass**：综合子域名枚举工具
- **ffuf**：基于 HTTP 的枚举工具（可用于无 DNS 的环境）

**注意**：本靶场没有 DNS 服务器，因此依赖 DNS 的工具不会得到结果。请使用基于 HTTP 的方法。

---

## 第二部分：在靶场环境中模拟子域名发现

### 本靶场的操作方式

由于没有 DNS 基础设施，本靶场按以下步骤模拟子域名发现：

1. **测试 IP 地址**：找出正在运行的服务
2. **分析 HTTP 响应**：判断不同地址对应的服务
3. **手动映射主机名**：在 `/etc/hosts` 中为发现的 IP 地址设置主机名

### ⚠️ 重要：配置 `/etc/hosts`

**必须先将子域名写入 `/etc/hosts`，才能通过主机名访问。**

这是本靶场的模拟要求，真实环境中的发现流程有所不同。

---

## 操作步骤

### 第 1 步：将主站写入 `/etc/hosts`

先将主站域名添加到 `/etc/hosts`：

```bash
# 从靶场面板读取目标 IP
# 例如，目标 IP 为 10.X.Y.127 时，main.lab 对应这个地址
# 请替换为实际 IP
sudo bash -c 'echo "<target_ip>    main.lab" >> /etc/hosts'

# 验证映射是否已添加
cat /etc/hosts | grep lab
```

### 第 2 步：初步侦察

测试主站是否可访问：

```bash
curl http://main.lab
# 也可以直接通过 IP 测试
curl http://<target_ip>
```

### 第 3 步：根据 IP 地址发现服务

此环境无法进行 DNS 枚举，因此需要直接测试 IP 地址，再识别相应服务。

**方法：先测试 IP 地址，再建立主机名映射**

1. **创建子域名字典：**
   ```bash
   echo -e "admin\napi\ndev\ntest\nstaging\nwww\nmail\nftp" > subdomains.txt
   cat subdomains.txt
   ```

2. **确定目标子网：**
   ```bash
   # 若目标 IP 为 10.X.Y.127，则子网前缀为 10.X.Y
   # 本靶场的其他服务可能位于偏移 131、137 等地址
   BASE_IP="10.X.Y"  # 替换为靶场面板显示的实际子网前缀
   ```

3. **测试可能的 IP 地址：**
   ```bash
   # 测试本靶场中的候选 IP 地址
   for offset in 127 131 137 141 145; do
       ip="${BASE_IP}.${offset}"
       echo "Testing $ip..."
       status_code=$(curl -s -o /dev/null -w "%{http_code}" http://$ip)
       if [ "$status_code" = "200" ] || [ "$status_code" = "301" ] || [ "$status_code" = "302" ]; then
           echo "[+] Found active service at $ip - HTTP $status_code"
       fi
   done
   ```

   **预期输出：**
   ```
   Testing <base_subnet>.127...
   [+] Found active service at <base_subnet>.127 - HTTP 200
   Testing <base_subnet>.131...
   [+] Found active service at <base_subnet>.131 - HTTP 200
   Testing <base_subnet>.137...
   [+] Found active service at <base_subnet>.137 - HTTP 200
   Testing <base_subnet>.141...
   Testing <base_subnet>.145...
   ```

4. **在 `/etc/hosts` 中映射发现的 IP 地址：**
   ```bash
   # 根据扫描结果，将子域名和对应 IP 写入 /etc/hosts
   # 本靶场通常是偏移 131 对应 admin，偏移 137 对应 api
   sudo bash -c 'echo "<discovered_ip>    admin.lab" >> /etc/hosts'
   sudo bash -c 'echo "<discovered_ip>    api.lab" >> /etc/hosts'
   
   # 验证映射
   cat /etc/hosts | grep lab
   ```

5. **通过主机名测试子域名：**
   ```bash
   for subdomain in $(cat subdomains.txt); do
       echo "Testing $subdomain.lab..."
       status_code=$(curl -s -o /dev/null -w "%{http_code}" http://$subdomain.lab 2>/dev/null)
       if [ "$status_code" = "200" ] || [ "$status_code" = "301" ] || [ "$status_code" = "302" ]; then
           echo "[+] Found: $subdomain.lab - HTTP $status_code"
       elif [ -n "$status_code" ] && [ "$status_code" != "000" ]; then
           echo "[-] $subdomain.lab - HTTP $status_code"
       else
           echo "[-] $subdomain.lab - Not in /etc/hosts or wrong IP"
       fi
   done
   ```

   **预期输出：**
   ```
   Testing admin.lab...
   [+] Found: admin.lab - HTTP 200
   Testing api.lab...
   [+] Found: api.lab - HTTP 200
   Testing dev.lab...
   [-] dev.lab - Not in /etc/hosts or wrong IP
   Testing test.lab...
   [-] test.lab - Not in /etc/hosts or wrong IP
   ...
   ```

### 第 4 步：使用 HTTP 工具枚举（可选方法）

也可以使用不依赖 DNS 查询的 HTTP 工具：

**使用 FFUF（基于 HTTP）：**

```bash
# FFUF 直接测试 HTTP 响应，不进行 DNS 枚举
ffuf -w subdomains.txt -u http://FUZZ.lab -mc 200,301,302 -t 20

# 注意：仍须先在 /etc/hosts 中添加相应主机名
# 配置完成后可批量测试，减少手动操作
```

**使用自定义脚本：**

```bash
#!/bin/bash
DOMAIN="lab"
WORDLIST="subdomains.txt"

while read subdomain; do
    echo "Testing $subdomain.$DOMAIN..."
    status_code=$(curl -s -o /dev/null -w "%{http_code}" http://$subdomain.$DOMAIN 2>/dev/null)
    if [ "$status_code" = "200" ] || [ "$status_code" = "301" ] || [ "$status_code" = "302" ]; then
        echo "[+] Found: $subdomain.$DOMAIN - HTTP $status_code"
    fi
done < $WORDLIST
```

### 第 5 步：访问管理端并获取 Flag

发现管理端子域名后：

1. **验证管理端可访问：**
   ```bash
   curl -I http://admin.lab
   ```

   **预期输出：**
   ```
   HTTP/1.1 200 OK
   Server: Apache/2.4.52
   Content-Type: text/html
   ```

2. **获取首页：**
   ```bash
   curl http://admin.lab
   ```

3. **读取 Flag：**
   ```bash
   curl http://admin.lab/flag.txt
   ```

   **预期输出：**
   ```
   OCR{subd0m41n_d1sc0v3ry_b4s1c}
   ```

4. **如有需要，检查其他可能的位置：**
   ```bash
   curl http://admin.lab/flag
   curl http://admin.lab/FLAG.txt
   curl http://admin.lab/.flag.txt
   ```

**Flag：**
```
OCR{subd0m41n_d1sc0v3ry_b4s1c}
```

---

## DNS 工具演示（本靶场中预期失败）

以下命令展示依赖 DNS 的枚举工具。由于本靶场没有 DNS 服务器，**这些命令在这里不会得到有效结果**。

### 失败原因

- **没有 DNS 服务器**：靶场未提供 DNS 基础设施
- **无法进行 DNS 解析**：工具无法查询 DNS 记录
- **预期行为**：命令失败或不返回结果

### dnsrecon（仅作演示）

```bash
# 此命令在本靶场中无法得到结果
# 它需要 DNS 服务器，而本靶场没有提供
dnsrecon -d lab -D /usr/share/wordlists/dnsmap.txt -t brt
```

**预期结果**：命令失败或不返回结果，这是正常现象。

### Gobuster DNS（仅作演示）

```bash
# 此命令在本靶场中无法得到结果
# 较新版本的 gobuster 使用 --domain，而不是 -d
gobuster dns --domain lab -w /usr/share/wordlists/dnsmap.txt
```

**预期结果**：命令失败或不返回结果，这是正常现象。

**注意**：在有 DNS 服务器的真实环境中，这些工具可以使用。本靶场请采用基于 HTTP 的方法。

---

## 可用的 HTTP 工具

以下工具直接测试 HTTP 响应，不需要进行 DNS 枚举：

### FFUF

```bash
# 基于 HTTP 的子域名枚举
# 注意：必须先在 /etc/hosts 中添加子域名映射
ffuf -w subdomains.txt -u http://FUZZ.lab -mc 200,301,302 -t 20

# 使用自定义字典
ffuf -w /usr/share/wordlists/dnsmap.txt -u http://FUZZ.lab -mc 200 -t 20
```

### 自定义 Bash 脚本

```bash
#!/bin/bash
DOMAIN="lab"
WORDLIST="subdomains.txt"

while read subdomain; do
    echo "Testing $subdomain.$DOMAIN..."
    status_code=$(curl -s -o /dev/null -w "%{http_code}" http://$subdomain.$DOMAIN 2>/dev/null)
    if [ "$status_code" = "200" ] || [ "$status_code" = "301" ] || [ "$status_code" = "302" ]; then
        echo "[+] Found: $subdomain.$DOMAIN - HTTP $status_code"
    fi
done < $WORDLIST
```

---

## 故障排查

### 出现“Could not resolve host”错误

**原因**：`/etc/hosts` 中没有该子域名，或对应 IP 有误。

**解决方法**：
```bash
# 将子域名添加到 /etc/hosts
sudo bash -c 'echo "<discovered_ip>    api.lab" >> /etc/hosts'

# 检查映射
cat /etc/hosts | grep api.lab

# 再次测试
curl -I http://api.lab
```

### 所有子域名都返回 404

**原因**：`/etc/hosts` 中的 IP 地址不正确。

**解决方法**：
```bash
# 先直接测试 IP
curl -I http://<discovered_ip>

# 如果 IP 可访问，再检查 /etc/hosts 中的映射
cat /etc/hosts | grep <discovered_ip>
```

### DNS 工具没有结果

**这是预期现象。**本靶场没有 DNS 服务器，`dnsrecon`、`gobuster dns` 等依赖 DNS 的工具无法得到结果。请改用 HTTP 方法。

---

## 完成标准

- ✅ 已将主站域名添加到 `/etc/hosts`
- ✅ 通过 IP 扫描找到正在运行的服务
- ✅ 在 `/etc/hosts` 中映射发现的 IP 地址和主机名
- ✅ 可以通过主机名测试子域名
- ✅ 已发现 admin 和 api 子域名
- ✅ 可以访问管理端子域名
- ✅ 已从管理端获取 Flag
- ✅ 已确认 Flag 格式为 `OCR{...}`

---

## 知识总结

### 真实环境与本靶场的差异

| 真实环境 | 本靶场 |
|------------|----------------|
| 有 DNS 服务器 | 没有 DNS 基础设施 |
| 可以使用 DNS 枚举工具 | DNS 枚举工具无法得到结果 |
| 主机名通常可自动解析 | 必须手动配置 `/etc/hosts` |
| 查询 DNS 记录 | 直接测试 IP 地址 |

### 本节收获

1. **基本概念**：真实环境中如何发现子域名
2. **模拟流程**：如何在没有 DNS 的环境中练习
3. **HTTP 枚举**：如何测试 IP 地址及 HTTP 响应
4. **手动映射**：如何在 `/etc/hosts` 中建立主机名映射

---

## 延伸阅读

- OWASP：子域名接管测试
- DNS 枚举技术（适用于真实环境）
- 证书透明度日志
- 基于 HTTP 的子域名发现

---

## 常见错误

- ❌ 未注意本靶场没有 DNS 服务，却直接使用 DNS 枚举工具
- ❌ 测试前未将子域名添加到 `/etc/hosts`
- ❌ 误以为本靶场可以进行 DNS 枚举
- ❌ 未先直接测试 IP 地址
- ❌ 在 `/etc/hosts` 中填写了错误的 IP 地址

## 提示

1. 先直接测试 IP 地址
2. 在 `/etc/hosts` 中为发现的 IP 地址建立主机名映射
3. 使用 `ffuf`、`curl` 等 HTTP 工具
4. 管理端子域名包含 Flag
5. Flag 位于管理端的 `/flag.txt`
