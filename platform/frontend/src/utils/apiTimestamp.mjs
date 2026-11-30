// API timestamps without an offset are UTC.
export function apiTimestamp(value) {
  if (typeof value !== 'string' || !value.trim()) return NaN
  const s = value.trim()
  return Date.parse(/^\d{4}-\d\d-\d\d[T ]\d\d:\d\d(?::\d\d(?:\.\d+)?)?$/.test(s) ? s.replace(' ', 'T') + 'Z' : s)
}
