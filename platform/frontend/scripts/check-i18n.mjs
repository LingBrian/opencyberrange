import { readFileSync } from 'node:fs'
import { resolve, dirname } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..')
async function load(name) {
  const source = readFileSync(resolve(root, 'src/locales', name), 'utf8')
  return (await import(`data:text/javascript,${encodeURIComponent(source)}`)).default
}
function flatten(object, prefix = '') {
  return Object.fromEntries(Object.entries(object).flatMap(([key, value]) => {
    const path = prefix ? `${prefix}.${key}` : key
    return typeof value === 'string' ? [[path, value]] : Object.entries(flatten(value, path))
  }))
}
const en = flatten(await load('en-US.js'))
const zh = flatten(await load('zh-CN.js'))
const missing = Object.keys(en).filter(key => !(key in zh))
const extra = Object.keys(zh).filter(key => !(key in en))
const used = new Set()
for (const file of ['App.vue', 'components/AppSidebar.vue', 'components/GuidedTour.vue', 'components/PrebuildBanner.vue', 'views/Login.vue', 'views/Register.vue', 'views/Setup.vue', 'views/StudentDashboard.vue', 'views/Curriculum.vue', 'views/WorkbooksLanding.vue', 'views/ChangePassword.vue']) {
  const source = readFileSync(resolve(root, 'src', file), 'utf8')
  for (const match of source.matchAll(/\bt\('([^']+)'\)/g)) used.add(match[1])
}
const undefinedKeys = [...used].filter(key => !(key in en))
if (missing.length || extra.length || undefinedKeys.length) {
  console.error({ missing, extra, undefinedKeys })
  process.exitCode = 1
} else {
  console.log(`${Object.keys(en).length} locale keys aligned; ${used.size} referenced keys found`)
}
