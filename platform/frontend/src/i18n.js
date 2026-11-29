import { createI18n } from 'vue-i18n'
import enUS from './locales/en-US'
import zhCN from './locales/zh-CN'
import axios from 'axios'

export const LOCALE_STORAGE_KEY = 'ocr_locale'
const saved = localStorage.getItem(LOCALE_STORAGE_KEY)
const initialLocale = saved === 'en-US' ? 'en-US' : 'zh-CN'

export const i18n = createI18n({
  legacy: false,
  locale: initialLocale,
  fallbackLocale: 'en-US',
  messages: { 'zh-CN': zhCN, 'en-US': enUS },
})

export function setLocale(locale) {
  if (locale !== 'zh-CN' && locale !== 'en-US') return
  i18n.global.locale.value = locale
  localStorage.setItem(LOCALE_STORAGE_KEY, locale)
  document.documentElement.lang = locale
  document.title = i18n.global.t('common.pageTitle')
  axios.defaults.headers.common['Accept-Language'] = locale
}

setLocale(initialLocale)
