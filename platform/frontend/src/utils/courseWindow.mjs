// API timestamps without an offset are UTC. Missing bounds leave a course open.
function timestamp(value) {
  if (typeof value !== 'string' || !value.trim()) return NaN
  const s = value.trim()
  return Date.parse(/^\d{4}-\d\d-\d\d[T ]\d\d:\d\d(?::\d\d(?:\.\d+)?)?$/.test(s) ? s.replace(' ', 'T') + 'Z' : s)
}
export function courseWindow(course, now = Date.now()) {
  if (now > timestamp(course.end_date)) return 'ended'
  if (now < timestamp(course.start_date)) return 'upcoming'
  return 'active'
}
