import { scenarioCatalogs } from './scenarioContent.mjs'

// Presentation-only pairs. Match both the stable slug and exact upstream text:
// custom/updated curricula should fall back rather than show stale translations.
const failedLogins = new Map([
  ['Failed Login Attempt Analysis', 'SSH 登录失败分析'],
  ['Analyze SSH authentication logs for attack patterns', '分析 SSH 认证日志，识别攻击模式'],
  ['Identify brute-force login attempts', '识别暴力猜测密码的登录尝试'],
  ['Count failed authentication attempts per IP address', '按 IP 地址统计认证失败次数'],
  ['Differentiate legitimate login failures from attacks', '区分正常用户的登录失败与攻击行为'],
  ['Capture the flag', '获取 Flag'],
])
const logCorrelation = new Map([
  ['Horizon Aerospace - Log Correlation Investigation', 'Horizon Aerospace：日志关联调查'],
  ['Correlate timestamps between a PCAP and server log files to reconstruct an attack timeline', '对照 PCAP 抓包与服务器日志中的时间戳，还原事件时间线'],
  ["Identify the attacker's IP address by cross-referencing network and host evidence", '交叉核对网络和主机证据，确定攻击来源的 IP 地址'],
  ['Determine the compromised user account from authentication logs', '通过认证日志确定失陷的用户账号'],
  ['Trace exfiltrated data through web server access logs', '查阅 Web 服务器访问日志，追踪外泄的数据'],
  ['Assemble the composite flag from evidence tokens embedded across PCAP traffic', '从 PCAP 流量中收集证据片段，拼出完整的 Flag'],
])
const httpTraffic = new Map([
  ['HTTP Traffic Analysis', 'HTTP 流量分析'],
  ['Download and open PCAP files in Wireshark', '下载 PCAP 文件并在 Wireshark 中打开'],
  ['Apply display filters to isolate HTTP traffic', '使用显示过滤器筛选 HTTP 流量'],
  ['Analyze HTTP POST requests for form data', '分析 HTTP POST 请求中的表单数据'],
  ['Extract cleartext credentials from unencrypted traffic', '从未加密流量中找出以明文传输的凭据'],
  ['Understand why HTTPS is critical for sensitive data', '理解 HTTPS 对保护敏感数据的重要性'],
])
const catalogs = new Map([
  ['network-12-1-firewall-fundamentals', new Map([
    ['Firewall Fundamentals - Controlling Inbound Traffic', '防火墙基础：控制入站流量'],
    ['Explain what a firewall does and why it is placed between network segments', '说明防火墙的作用，以及为何将其部署在网段之间'],
    ['Identify the components of an iptables rule (chain, protocol, port, source, action)', '识别 iptables 规则的组成部分：链、协议、端口、来源和动作'],
    ['Observe live network traffic flowing through a firewall using a monitoring tool', '使用监控工具观察经过防火墙的实时网络流量'],
    ['Write iptables FORWARD chain rules to allow specific traffic and block unwanted connections', '为 iptables 的 FORWARD 链编写规则，放行指定流量并阻止不需要的连接'],
    ['Verify firewall effectiveness by comparing traffic flow before and after rule application', '对比规则生效前后的流量，验证防火墙是否达到预期效果'],
    ['Capture the flag', '获取 Flag'],
  ])],
  ['network-12-2-firewall-policy-hardening', new Map([
    ['Firewall Policy Hardening - Defense in Depth', '防火墙策略加固：纵深防御'],
    ['Write source-specific iptables rules to block traffic from a known hostile IP', '编写按来源匹配的 iptables 规则，阻止来自已知恶意 IP 的流量'],
    ['Explain why source-specific blocking alone is insufficient (defense in depth)', '从纵深防御的角度说明，仅封禁特定来源为何不够'],
    ['Build a general default-deny FORWARD policy that protects against any source', '为 FORWARD 链制定适用于所有来源的默认拒绝策略'],
    ['Demonstrate understanding of first-match-wins rule processing order', '说明规则顺序如何影响处理结果：先匹配的规则优先生效'],
    ['Diagnose and fix a misconfigured ruleset where rule order defeats the intended policy', '诊断并修正规则顺序错误导致策略失效的问题'],
    ['Capture the flag', '获取 Flag'],
  ])],
  ['network-1-3-dns-anomaly-detection', new Map([
    ['DNS Query Anomaly Detection', 'DNS 查询异常检测'],
    ['Understand DNS fundamentals and why attackers abuse DNS', '理解 DNS 的工作原理，以及它为何会被攻击者滥用'],
    ['Analyze DNS query logs for suspicious patterns', '分析 DNS 查询日志，识别可疑模式'],
    ['Identify characteristics of malware C2 domains', '识别恶意软件命令与控制（C2）域名的特征'],
    ['Differentiate normal DNS traffic from data exfiltration', '区分正常 DNS 流量与数据外泄活动'],
    ['Extract attacker infrastructure information', '从日志中提取与攻击者基础设施有关的信息'],
    ['Capture the flag', '获取 Flag'],
  ])],
  ['network-1-1-port-scan-detection', new Map([
    ['Suspicious Port Scan Detection', '可疑端口扫描检测'],
    ['Analyze firewall logs for suspicious patterns', '分析防火墙日志，识别可疑模式'],
    ['Identify port scanning behavior', '识别端口扫描行为'],
    ['Differentiate normal traffic from reconnaissance', '区分正常流量与侦察活动'],
    ['Extract attacker information', '从日志中提取与攻击者有关的信息'],
    ['Capture the flag', '获取 Flag'],
  ])],
  ['network-1-2-http-traffic-analysis', httpTraffic],
  ['network-1-4-failed-login-analysis', failedLogins],
  ['network-1-2-log-correlation', logCorrelation],
])

for (const [slug, source, translation] of [
  ["network-1-4-failed-login-analysis", "MediCare Regional Hospital's SSH server is experiencing unusual authentication failures. As a SOC analyst, investigate the SSH authentication logs to identify potential brute-force attacks and document your findings.", "MediCare 地区医院的 SSH 服务器出现了异常数量的认证失败。你将以安全运营中心分析员的身份检查认证日志，识别可能的暴力猜测密码行为，并记录调查结果。"],
  ["network-1-2-log-correlation", "Correlate evidence across a PCAP capture, authentication logs, and web server access logs to trace an attacker's lateral movement, identify the compromised account, and determine what was exfiltrated.", "综合分析 PCAP 抓包、认证日志和 Web 服务器访问日志，重建攻击者的横向移动过程，确定失陷账号及外泄数据。"],
  ["network-1-2-http-traffic-analysis", "MediCare Regional Hospital captured suspicious network traffic showing cleartext HTTP authentication. Analyze the packet capture in Wireshark to find credentials transmitted insecurely.", "MediCare 地区医院捕获的可疑流量中出现了明文 HTTP 认证。请在 Wireshark 中分析抓包，找出未受加密保护的凭据。"],
  ["network-1-3-dns-anomaly-detection", "MediCare Regional Hospital suspects malware on a workstation based on unusual network behavior. As a SOC analyst, analyze DNS query logs to identify suspicious domain lookups that indicate command-and-control (C2) communication.", "异常网络行为使 MediCare 地区医院怀疑一台工作站感染了恶意软件。请分析 DNS 查询日志，查找可能与命令与控制（C2）通信有关的域名查询。"],
  ["network-1-1-port-scan-detection", "MediCare Regional Hospital's firewall is logging unusual connection attempts. As a junior SOC analyst, identify the port scanning activity and determine the attacker's pattern.", "MediCare 地区医院的防火墙记录了异常连接请求。作为初级安全运营分析员，你需要识别端口扫描活动，并归纳其行为模式。"],
  ["network-12-1-firewall-fundamentals", "A third-party contractor's development server is sending suspicious traffic to your internal web server. SSH into the firewall, observe live traffic, and write iptables rules to allow only legitimate HTTP/HTTPS while blocking everything else.", "第三方承包商的开发服务器正在向内部 Web 服务器发送可疑流量。通过 SSH 登录防火墙观察实时流量，并编写 iptables 规则，仅放行正常的 HTTP 和 HTTPS 流量。"],
  ["network-12-2-firewall-policy-hardening", "The Apex contractor situation has escalated. Write source-specific blocks, then build a comprehensive default-deny firewall policy that protects the web server from any source, not just the known bad actor. Learn why rule order determines whether your policy actually works.", "Apex 承包商相关事件进一步升级。先按来源阻止已知威胁，再为 Web 服务器建立默认拒绝策略，使防护不局限于已知来源。比较规则顺序如何影响策略的实际效果。"],
]) catalogs.get(slug).set(source, translation)

// Network track: session-analysis exercises.
for (const [slug, entries] of new Map([
  ["network-1-1-packet-capture-analysis", new Map([
    ["Avalon Biotech - Suspicious Traffic Analysis", "Avalon 生物科技：可疑流量分析"],
    ["Avalon Biotech suspects an insider is exfiltrating sensitive data. Analyze a packet capture from their network to identify the attack vectors, extract credentials, and trace the data exfiltration chain.", "Avalon 生物科技怀疑有内部人员正在外泄敏感数据。请分析其网络抓包，识别攻击入口、提取凭据，并追踪数据外泄链条。"],
    ["Analyze a network packet capture using command-line tools (tcpdump, tshark)", "使用命令行工具（tcpdump、tshark）分析网络抓包"],
    ["Identify suspicious HTTP traffic and extract leaked credentials from POST requests", "识别可疑的 HTTP 流量，并从 POST 请求中提取泄露的凭据"],
    ["Reconstruct FTP sessions to discover data exfiltration activity", "还原 FTP 会话，发现数据外泄活动"],
    ["Detect DNS-based data exfiltration techniques", "识别基于 DNS 的数据外泄手法"],
    ["Capture the flag", "获取 Flag"],
  ])],
  ["network-2-1-ftp-credential-extraction", new Map([
    ["FTP Credential Extraction", "FTP 凭据提取"],
    ["As a network analyst at MediCare, analyze captured traffic to extract FTP credentials used by an unauthorized user to access sensitive patient records.", "作为 MediCare 的网络分析员，请分析捕获的流量，提取未经授权的用户访问敏感病历所使用的 FTP 凭据。"],
    ["SSH into network analyst workstation", "通过 SSH 登录网络分析员工作站"],
    ["Download and analyze packet capture files", "下载并分析抓包文件"],
    ["Filter FTP traffic in Wireshark", "在 Wireshark 中筛选 FTP 流量"],
    ["Extract cleartext FTP credentials", "提取以明文传输的 FTP 凭据"],
    ["Understand FTP protocol security weaknesses", "理解 FTP 协议的安全缺陷"],
    ["Capture the flag", "获取 Flag"],
  ])],
  ["network-2-2-smtp-email-analysis", new Map([
    ["SMTP Email Content Analysis", "SMTP 邮件内容分析"],
    ["Investigate a data exfiltration incident by analyzing email traffic captured from MediCare's network. Extract sensitive information sent via unencrypted SMTP.", "通过分析从 MediCare 网络捕获的邮件流量，调查一起数据外泄事件，提取经未加密 SMTP 发送的敏感信息。"],
    ["SSH into network analyst workstation", "通过 SSH 登录网络分析员工作站"],
    ["Analyze SMTP protocol traffic in Wireshark", "在 Wireshark 中分析 SMTP 协议流量"],
    ["Reconstruct email messages from packet captures", "从抓包中还原邮件内容"],
    ["Extract email attachments and content", "提取邮件附件和正文"],
    ["Understand email protocol security risks", "理解邮件协议的安全风险"],
    ["Capture the flag", "获取 Flag"],
  ])],
  ["network-2-3-http-session-hijacking", new Map([
    ["HTTP Session Cookie Extraction", "HTTP 会话 Cookie 提取"],
    ["Analyze HTTP traffic to extract session cookies showing unauthorized access.\nLearn how session hijacking works and why HTTPS is critical.\n", "分析 HTTP 流量，提取显示越权访问的会话 Cookie。\n了解会话劫持的原理，以及 HTTPS 为何至关重要。"],
    ["SSH into network analyst workstation", "通过 SSH 登录网络分析员工作站"],
    ["Analyze packet capture files directly on the server using tshark", "在服务器上使用 tshark 直接分析抓包文件"],
    ["Filter HTTP traffic using tshark display filters", "使用 tshark 显示过滤器筛选 HTTP 流量"],
    ["Identify session cookie establishment (Set-Cookie headers)", "识别会话 Cookie 的建立过程（Set-Cookie 响应头）"],
    ["Detect session hijacking by finding reused cookies from different IP addresses", "通过发现不同 IP 地址复用同一 Cookie，识别会话劫持"],
    ["Extract the stolen session cookie value using command-line tools", "使用命令行工具提取被盗的会话 Cookie 值"],
    ["Understand the security risks of unencrypted HTTP session management", "理解未加密 HTTP 会话管理的安全风险"],
    ["Capture the flag", "获取 Flag"],
  ])],
  ["network-2-4-dns-exfiltration", new Map([
    ["DNS Data Exfiltration Analysis", "DNS 数据外泄分析"],
    ["Analyze DNS traffic to detect and decode data exfiltration via DNS tunneling.\nLearn how attackers abuse DNS to bypass security controls and steal sensitive data.\n", "分析 DNS 流量，检测并解码通过 DNS 隧道实施的数据外泄。\n了解攻击者如何滥用 DNS 绕过安全控制、窃取敏感数据。"],
    ["SSH into network analyst workstation", "通过 SSH 登录网络分析员工作站"],
    ["Analyze DNS traffic capture using Wireshark or tshark", "使用 Wireshark 或 tshark 分析 DNS 流量抓包"],
    ["Identify suspicious DNS query patterns indicating tunneling", "识别表明存在隧道通信的可疑 DNS 查询模式"],
    ["Extract DNS query subdomains containing exfiltrated data", "提取携带外泄数据的 DNS 查询子域名"],
    ["Decode hexadecimal-encoded data from DNS queries", "解码 DNS 查询中十六进制编码的数据"],
    ["Recover the exfiltrated information and evidence", "还原被外泄的信息与证据"],
    ["Understand how DNS tunneling bypasses security controls", "理解 DNS 隧道如何绕过安全控制"],
    ["Capture the flag", "获取 Flag"],
  ])],
  ["network-2-5-attack-chain-analysis", new Map([
    ["Multi-Stage Attack Chain Analysis", "多阶段攻击链分析"],
    ["Analyze a complete cyber attack showing initial access, lateral movement, and data exfiltration.\nLearn to identify attack stages, extract indicators of compromise, and reconstruct attack timelines.\n", "分析一次包含初始访问、横向移动和数据外泄的完整网络攻击。\n学习识别攻击阶段、提取失陷指标（IoC）并重建攻击时间线。"],
  ])],
])) catalogs.set(slug, entries)

export const defensiveExerciseSlugs = Object.freeze([...catalogs.keys()])

export function exerciseDisplayName(locale, lab) {
  return lab.display_name || localizeExerciseText(locale, lab.slug, lab.name)
}

export function matchesExerciseSearch(locale, lab, query) {
  const term = query.trim().toLowerCase()
  if (!term) return true
  return [lab.name, lab.display_name, localizeExerciseText(locale, lab.slug, lab.name),
    lab.description, localizeExerciseText(locale, lab.slug, lab.description)]
    .some(value => typeof value === 'string' && value.toLowerCase().includes(term))
}

export function localizeExerciseText(locale, slug, text) {
  if (locale !== 'zh-CN') return text
  // Scenario prose lives in a separate catalog; it is longer than the title /
  // objective strings and must still fall back to the exact English original.
  return catalogs.get(slug)?.get(text) ?? scenarioCatalogs.get(slug)?.get(text) ?? text
}
