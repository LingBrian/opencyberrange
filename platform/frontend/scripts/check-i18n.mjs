import { readFileSync, readdirSync } from 'node:fs'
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
// Compare the set, not the order or number of occurrences: translations may
// reorder or repeat an argument. Vue I18n literal interpolations are not args.
const params = text => [...new Set([...text.matchAll(/\{\s*([A-Za-z_][\w-]*|\d+)\s*\}/g)].map(match => match[1]))].sort()
const placeholderErrors = Object.keys(en).filter(key => key in zh).flatMap(key => {
  const english = params(en[key]), chinese = params(zh[key])
  return JSON.stringify(english) === JSON.stringify(chinese) ? [] : [{ key, english, chinese }]
})
const used = new Set()
function scan(dir) {
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const path = resolve(dir, entry.name)
    if (entry.isDirectory()) scan(path)
    else if (/\.(vue|m?js)$/.test(entry.name) && !path.replaceAll('\\', '/').includes('/locales/')) {
      const source = readFileSync(path, 'utf8')
      for (const match of source.matchAll(/\bt\('([^']+)'/g)) used.add(match[1])
    }
  }
}
scan(resolve(root, 'src'))
const undefinedKeys = [...used].filter(key => !(key in en))
if (missing.length || extra.length || undefinedKeys.length || placeholderErrors.length) {
  console.error({ missing, extra, undefinedKeys, placeholderErrors })
  process.exitCode = 1
} else {
  console.log(`${Object.keys(en).length} locale keys aligned; ${used.size} referenced keys found`)
}
