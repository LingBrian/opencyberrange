import { apiTimestamp } from './apiTimestamp.mjs'

export function courseWindow(course, now = Date.now()) {
  if (now > apiTimestamp(course.end_date)) return 'ended'
  if (now < apiTimestamp(course.start_date)) return 'upcoming'
  return 'active'
}
