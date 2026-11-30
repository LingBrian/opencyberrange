import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import test from 'node:test'
import { computed } from 'vue'
import { createI18n } from 'vue-i18n'
import { platformLabel, timeRangePresets } from '../src/utils/platformLabels.mjs'

async function catalog(locale) {
  const source = readFileSync(new URL(`../src/locales/${locale}.js`, import.meta.url), 'utf8')
  return (await import(`data:text/javascript,${encodeURIComponent(source)}`)).default
}
const messages = { 'en-US': await catalog('en-US'), 'zh-CN': await catalog('zh-CN') }
const composer = () => createI18n({ legacy: false, locale: 'zh-CN', messages }).global

test('switching locale updates monitoring presets without changing API values', () => {
  const { t, locale } = composer()
  const presets = computed(() => timeRangePresets(t, { includeAll: true }))
  const keys = ['1h', '6h', '24h', '7d', '', 'custom']
  assert.deepEqual(presets.value.map(p => p.key), keys)
  assert.equal(presets.value[1].label, '6 小时')
  locale.value = 'en-US'
  assert.equal(presets.value[1].label, '6h')
  assert.deepEqual(presets.value.map(p => p.key), keys)
  assert.deepEqual(timeRangePresets(t).map(p => p.key), keys.filter(Boolean))
})

test('settings and events update on locale change; unknown API fields keep their fallback', () => {
  const i18n = composer()
  const label = computed(() => platformLabel(i18n, 'settings', 'jwt_expiration_hours.label', 'session'))
  const event = computed(() => platformLabel(i18n, 'activityEvents', 'user_approved', 'User Approved'))
  assert.equal(label.value, '登录会话有效期')
  assert.equal(event.value, '用户已获批')
  assert.equal(platformLabel(i18n, 'activityEvents', 'custom_event', 'Custom event'), 'Custom event')
  assert.equal(platformLabel(i18n, 'settings', 'vpn_enabled.unit', ''), '')
  i18n.locale.value = 'en-US'
  assert.equal(label.value, 'Session Lifetime')
  assert.equal(event.value, 'User Approved')
})

test('email validation renders the literal example in both locales', () => {
  const i18n = composer()
  for (const locale of Object.keys(messages)) {
    i18n.locale.value = locale
    assert.match(i18n.t('validation.emailValid'), /name@domain\.tld/)
  }
})
