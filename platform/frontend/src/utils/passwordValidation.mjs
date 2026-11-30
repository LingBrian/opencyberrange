// Match the server's code-point bounds and ASCII complexity rules for NEW passwords.
// Never normalize or trim a password. Login must continue accepting existing accounts.
export function newPasswordError(value) {
  const length = Array.from(value).length
  if (length < 8) return 'validation.passwordLength'
  if (length > 128) return 'validation.passwordMaxLength'
  if (!/[A-Z]/.test(value)) return 'validation.passwordUpper'
  if (!/[a-z]/.test(value)) return 'validation.passwordLower'
  if (!/[0-9]/.test(value)) return 'validation.passwordNumber'
  return ''
}
