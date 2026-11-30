// A successful HTTP status is not enough (a misrouted proxy may serve HTML).
// Only persist a complete platform response. Authorization remains server-side.
export class InvalidSessionResponse extends Error {}

export function storeSession(data, storage = globalThis.localStorage) {
  if (typeof data?.access_token !== 'string' || !data.access_token.trim() ||
      typeof data.user?.username !== 'string' || !data.user.username.trim()) {
    throw new InvalidSessionResponse('Invalid session response')
  }
  const user = JSON.stringify(data.user)
  storage.setItem('user', user)
  try {
    storage.setItem('token', data.access_token)
  } catch (error) {
    storage.removeItem('user')
    storage.removeItem('token')
    throw error
  }
}
