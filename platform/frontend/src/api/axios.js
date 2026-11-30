import axios from 'axios'
import { currentLocale } from '../utils/localePreference.mjs'

// Create axios instance with default config
const api = axios.create({
  baseURL: '/api',
  headers: {
    'Content-Type': 'application/json'
  }
})

// Request interceptor to add auth token
api.interceptors.request.use(
  (config) => {
    config.headers['Accept-Language'] = currentLocale()
    const token = localStorage.getItem('token')
    if (token) {
      config.headers.Authorization = `Bearer ${token}`
    }
    return config
  },
  (error) => {
    return Promise.reject(error)
  }
)

// Response interceptor to handle auth errors
api.interceptors.response.use(
  (response) => response,
  (error) => {
    if (error.response?.status === 401) {
      // A late response belongs to the token that sent the request. Never
      // clear a newer login (or restored impersonation session) in another tab.
      const used = error.config?.headers?.Authorization
      const current = localStorage.getItem('token')
      if (used !== (current ? `Bearer ${current}` : undefined)) return Promise.reject(error)
      // If impersonating and token expired, restore original session
      const imp = sessionStorage.getItem('ocr_impersonating') === 'true'
      if (imp) {
        let saved
        try {
          saved = JSON.parse(sessionStorage.getItem('ocr_original_session') || 'null')
          if (!current || typeof saved?.token !== 'string' || !saved.token.trim() ||
              typeof JSON.parse(saved.user)?.username !== 'string') saved = null
        } catch { saved = null }
        if (saved) {
          localStorage.setItem('user', saved.user)
          localStorage.setItem('token', saved.token)
        } else {
          localStorage.removeItem('token')
          localStorage.removeItem('user')
        }
        sessionStorage.removeItem('ocr_impersonating')
        sessionStorage.removeItem('ocr_original_session')
        sessionStorage.removeItem('ocr_imp_meta')
        window.location.href = saved ? '/dashboard' : '/login'
      } else {
        // Token expired or invalid - redirect to login
        localStorage.removeItem('token')
        localStorage.removeItem('user')
        window.location.href = '/login'
      }
    }
    return Promise.reject(error)
  }
)

export default api
