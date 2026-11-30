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
  return locale === 'zh-CN' ? (catalogs.get(slug)?.get(text) ?? text) : text
}
