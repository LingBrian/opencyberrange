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
const catalogs = new Map([['network-1-4-failed-login-analysis', failedLogins]])

export function localizeExerciseText(locale, slug, text) {
  return locale === 'zh-CN' ? (catalogs.get(slug)?.get(text) ?? text) : text
}
