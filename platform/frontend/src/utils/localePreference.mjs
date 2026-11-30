export const LOCALE_STORAGE_KEY = 'ocr_locale'
const supported = value => value === 'zh-CN' || value === 'en-US'
let current = 'zh-CN'
try {
  const saved = globalThis.localStorage.getItem(LOCALE_STORAGE_KEY)
  if (supported(saved)) current = saved
} catch { /* Storage may be unavailable in restricted browsers. */ }

export const currentLocale = () => current
export function selectLocale(value, persist = true) {
  if (!supported(value)) return false
  current = value
  if (!persist) return true
  try { globalThis.localStorage.setItem(LOCALE_STORAGE_KEY, value) } catch { /* Keep session preference. */ }
  return true
}
