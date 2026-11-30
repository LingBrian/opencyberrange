/**
 * Composable for managing "View As" impersonation sessions.
 *
 * Stores original session in sessionStorage so it survives page refreshes
 * but is cleared when the tab closes.
 */

import { ref, computed } from 'vue'
import { storeSession } from '../utils/storeSession.mjs'

const ORIGINAL_SESSION_KEY = 'ocr_original_session'
const IMPERSONATION_KEY = 'ocr_impersonating'

// Reactive state (module-level singleton)
const impersonating = ref(
  sessionStorage.getItem(IMPERSONATION_KEY) === 'true'
)
// Preview metadata only supplies display labels. A damaged value must not
// break application startup or remove the visible read-only preview warning.
function getPreviewMeta() {
  try {
    const value = JSON.parse(sessionStorage.getItem('ocr_imp_meta') || 'null')
    return value && typeof value === 'object' && !Array.isArray(value) ? value : null
  } catch { return null }
}
const impersonationMeta = ref(getPreviewMeta())

export function useImpersonation() {
  const isImpersonating = computed(() => impersonating.value)

  /**
   * Start impersonation: save current session, swap in impersonation token.
   * @param {string} token - Impersonation JWT
   * @param {object} impUser - Impersonated user object
   * @param {object} originalUser - Original user object
   * @param {string} mode - "user" | "role_course" | "role_global"
   * @param {number|null} courseId
   * @param {string|null} courseName
   */
  function startImpersonation(token, impUser, originalUser, mode, courseId = null, courseName = null) {
    // Save current real session
    const original = {
      token: localStorage.getItem('token'),
      user: localStorage.getItem('user'),
      returnPath: window.location.pathname + window.location.search,
    }
    sessionStorage.setItem(ORIGINAL_SESSION_KEY, JSON.stringify(original))

    // Swap in impersonation session
    localStorage.setItem('token', token)
    localStorage.setItem('user', JSON.stringify(impUser))

    // Set impersonation flag and metadata
    sessionStorage.setItem(IMPERSONATION_KEY, 'true')
    const meta = {
      originalUser,
      impersonatedUser: impUser,
      mode,
      courseId,
      courseName,
    }
    sessionStorage.setItem('ocr_imp_meta', JSON.stringify(meta))

    // Update reactive state
    impersonating.value = true
    impersonationMeta.value = meta

    // Trigger App.vue reactivity
    if (window.__updateAuthState) window.__updateAuthState()
  }

  /**
   * Exit impersonation: restore the original session.
   * Optionally accepts a fresh token from the exit endpoint.
   */
  async function exitImpersonation(router) {
    const currentToken = localStorage.getItem('token')

    let saved = null
    try { saved = JSON.parse(sessionStorage.getItem(ORIGINAL_SESSION_KEY)) } catch { /* Invalid snapshot. */ }
    let session = null
    if (currentToken) {
      const controller = new AbortController()
      const timer = setTimeout(() => controller.abort(), 10000)
      try {
        const res = await fetch('/api/auth/impersonate/exit', {
          method: 'POST',
          signal: controller.signal,
          headers: { Authorization: `Bearer ${currentToken}`, 'Content-Type': 'application/json' },
        })
        if (res.ok) session = await res.json()
      } catch { /* If the session is still current, try its saved snapshot. */ }
      finally { clearTimeout(timer) }
    }
    // Another tab may have signed out or replaced the session during the request.
    const unchanged = currentToken === localStorage.getItem('token')
    let restored = false
    if (unchanged && currentToken) {
      try {
        storeSession(session ?? { access_token: saved?.token, user: JSON.parse(saved?.user ?? 'null') })
        restored = true
      } catch {
        localStorage.removeItem('token')
        localStorage.removeItem('user')
      }
    }
    const returnPath = restored ? (saved?.returnPath || '/dashboard') : '/login'

    // Clean up impersonation state
    sessionStorage.removeItem(ORIGINAL_SESSION_KEY)
    sessionStorage.removeItem(IMPERSONATION_KEY)
    sessionStorage.removeItem('ocr_imp_meta')

    impersonating.value = false
    impersonationMeta.value = null

    // Trigger App.vue reactivity
    if (window.__updateAuthState) window.__updateAuthState()

    // Navigate back
    if (router && unchanged) {
      router.push(returnPath)
    }
  }

  /**
   * Check if a 403 response is an impersonation block.
   * Useful in API call error handlers to show a toast.
   */
  function isImpersonationBlock(response) {
    return response?.status === 403 && response?.headers?.get('X-Impersonating') === 'true'
  }

  return {
    isImpersonating,
    impersonationMeta,
    startImpersonation,
    exitImpersonation,
    isImpersonationBlock,
  }
}
