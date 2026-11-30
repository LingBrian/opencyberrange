// Clipboard access may be denied on a LAN HTTP origin or by browser policy.
// Never log the text or substitute a less restricted clipboard mechanism.
export async function copyText(text) {
  if (typeof text !== 'string' || !text) return false
  try {
    await navigator.clipboard.writeText(text)
    return true
  } catch {
    return false
  }
}
