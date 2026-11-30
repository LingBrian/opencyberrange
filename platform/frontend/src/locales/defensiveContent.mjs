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
  ['network-1-2-http-traffic-analysis', httpTraffic],
  ['network-1-4-failed-login-analysis', failedLogins],
  ['network-1-2-log-correlation', logCorrelation],
])

export function exerciseDisplayName(locale, lab) {
  return lab.display_name || localizeExerciseText(locale, lab.slug, lab.name)
}

export function localizeExerciseText(locale, slug, text) {
  return locale === 'zh-CN' ? (catalogs.get(slug)?.get(text) ?? text) : text
}
