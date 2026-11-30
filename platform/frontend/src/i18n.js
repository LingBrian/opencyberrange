import { createI18n } from 'vue-i18n'
import enUS from './locales/en-US'
import zhCN from './locales/zh-CN'
import axios from 'axios'

import { currentLocale, selectLocale } from './utils/localePreference.mjs'
export { LOCALE_STORAGE_KEY } from './utils/localePreference.mjs'
const initialLocale = currentLocale()

export const i18n = createI18n({
  legacy: false,
  locale: initialLocale,
  fallbackLocale: 'en-US',
  messages: { 'zh-CN': zhCN, 'en-US': enUS },
})

export function setLocale(locale, persist = true) {
  if (!selectLocale(locale, persist)) return
  i18n.global.locale.value = locale
  document.documentElement.lang = locale
  document.title = i18n.global.t('common.pageTitle')
  axios.defaults.headers.common['Accept-Language'] = locale
}

setLocale(initialLocale)
