// Validation objects may include the rejected input (including secrets).
// Only display the API's human-readable message, never serialize whole objects.
export function formError(detail, fallback) {
  if (typeof detail === 'string') return detail.trim() || fallback
  if (!Array.isArray(detail)) return fallback
  const messages = detail.map(item => typeof item?.msg === 'string' ? item.msg.trim() : '').filter(Boolean)
  return messages.join('\n') || fallback
}
