// A successful HTTP status is not enough (a misrouted proxy may serve HTML).
// Only persist a complete platform response. Authorization remains server-side.
export class InvalidSessionResponse extends Error {}

export class SessionStorageUnavailable extends Error {}

export function storeSession(data, storage) {
  if (typeof data?.access_token !== 'string' || !data.access_token.trim() ||
      typeof data.user?.username !== 'string' || !data.user.username.trim()) {
    throw new InvalidSessionResponse('Invalid session response')
  }
  const user = JSON.stringify(data.user)
  try {
    storage ??= globalThis.localStorage
    storage.setItem('user', user)
    storage.setItem('token', data.access_token)
  } catch {
    for (const key of ['token', 'user']) {
      try { storage?.removeItem(key) } catch { /* Storage may also deny cleanup. */ }
    }
    throw new SessionStorageUnavailable('Session storage unavailable')
  }
}
