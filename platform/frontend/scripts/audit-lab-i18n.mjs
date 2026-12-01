// Report learner-facing lab text that still needs Chinese localization.
// Usage: npm run audit:labs -- [--details] [--strict] [--verify-diff]
import { readFileSync, readdirSync, existsSync } from 'node:fs'
import { resolve, relative, dirname, basename } from 'node:path'
import { fileURLToPath } from 'node:url'
import { execFileSync } from 'node:child_process'
import yaml from 'js-yaml'
import { localizeExerciseText } from '../src/locales/defensiveContent.mjs'

const platformRoot = resolve(dirname(fileURLToPath(import.meta.url)), '../..')
const repoRoot = resolve(platformRoot, '..')
const labsRoot = resolve(platformRoot, 'labs')
const details = process.argv.includes('--details')
const strict = process.argv.includes('--strict')
const verifyDiff = process.argv.includes('--verify-diff')
const coverage = process.argv.includes('--coverage')
const hasChinese = text => /[\u3400-\u9fff]/u.test(text)
function untranslatedLines(value) {
  if (typeof value !== 'string') return []
  let inCode = false
  const lines = []
  for (const [index, line] of value.split(/\r?\n/u).entries()) {
    const trimmed = line.trim()
    if (trimmed.startsWith('```')) { inCode = !inCode; continue }
    if (inCode || !trimmed || hasChinese(line)) continue
    const words = line.match(/[A-Za-z]{3,}/gu) || []
    if (words.length >= 3 || (index === 0 && words.length >= 1)) lines.push(index + 1)
  }
  return lines
}

function files(dir, basename) {
  const result = []
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const path = resolve(dir, entry.name)
    if (entry.isDirectory()) result.push(...files(path, basename))
    else if (entry.name === basename) result.push(path)
  }
  return result.sort()
}

function learnerFields(lab) {
  const fields = []
  for (const key of ['name', 'description', 'scenario', 'scenario_brief']) {
    if (typeof lab[key] === 'string') fields.push([key, lab[key]])
  }
  for (const [index, value] of (lab.objectives || []).entries()) {
    fields.push([`objectives[${index}]`, value])
  }
  for (const [index, hint] of (lab.hints || []).entries()) {
    fields.push([`hints[${index}]`, typeof hint === 'string' ? hint : hint?.text])
  }
  for (const [index, host] of (lab.hostnames || []).entries()) {
    if (host && typeof host === 'object') fields.push([`hostnames[${index}].description`, host.description])
  }
  for (const [index, cred] of (lab.credentials || []).entries()) {
    fields.push([`credentials[${index}].description`, cred?.description])
  }
  for (const [index, node] of (lab.topology?.nodes || []).entries()) {
    fields.push([`topology.nodes[${index}].label`, node?.label])
  }
  for (const [index, step] of (lab.test?.steps || []).entries()) {
    fields.push([`test.steps[${index}].name`, step?.name])
  }
  return fields.filter(([, value]) => typeof value === 'string' && value.trim())
}

function protectedData(lab) {
  const copy = structuredClone(lab)
  for (const key of ['name', 'description', 'scenario', 'scenario_brief']) delete copy[key]
  if (Array.isArray(copy.objectives)) copy.objectives = copy.objectives.map(() => null)
  if (Array.isArray(copy.hints)) {
    copy.hints = copy.hints.map(hint => {
      if (typeof hint === 'string') return null
      if (hint && typeof hint === 'object') delete hint.text
      return hint
    })
  }
  for (const host of copy.hostnames || []) if (host && typeof host === 'object') delete host.description
  for (const cred of copy.credentials || []) delete cred.description
  for (const node of copy.topology?.nodes || []) delete node.label
  for (const step of copy.test?.steps || []) delete step.name
  return copy
}

const findings = []
let yamlCount = 0
let displayOverrides = 0
// Per-track display coverage. A lab counts when its title, description and
// every objective are already Chinese in the source file, or when each has a
// Chinese overlay. Partial translation is not "done". Both paths matter: the
// Web track was translated in-source, so overlay-only counting under-reported it.
const han = value => /[\u4e00-\u9fff]/u.test(value)
const trackStats = new Map()
for (const path of files(labsRoot, 'lab.yaml')) {
  const lab = yaml.load(readFileSync(path, 'utf8'))
  yamlCount++
  const slug = lab.slug || basename(dirname(path))
  const track = relative(labsRoot, dirname(dirname(path))).split(/[\\/]/u)[0]
  const stat = trackStats.get(track) || { total: 0, full: 0, partial: 0, inSource: 0, overlay: 0 }
  stat.total++
  const required = [lab.name, lab.description, ...(lab.objectives || [])]
    .filter(value => typeof value === 'string' && value.trim())
  const covered = required.filter(value => localizeExerciseText('zh-CN', slug, value) !== value).length
  const sourceChinese = required.length > 0 && required.every(han)
  const overlayFull = required.length > 0 && covered === required.length
  if (sourceChinese) stat.inSource++
  if (overlayFull) stat.overlay++
  if (sourceChinese || overlayFull) stat.full++
  else if (covered) stat.partial++
  trackStats.set(track, stat)
  for (const [field, value] of learnerFields(lab)) {
    // Only count fields whose learner UI actually applies the overlay. Raw YAML
    // stays available for the protected-data comparison and English fallback.
    const shown = field === 'name' || field === 'description' || field.startsWith('objectives[')
      ? localizeExerciseText('zh-CN', lab.slug || basename(dirname(path)), value) : value
    if (shown !== value) displayOverrides++
    for (const line of untranslatedLines(shown)) {
      findings.push(`${relative(repoRoot, path)}: ${field}${value.includes('\n') ? ` line ${line}` : ''}`)
    }
  }
}

let readmeCount = 0
for (const path of files(labsRoot, 'README.md')) {
  readmeCount++
  let inCode = false
  for (const [index, line] of readFileSync(path, 'utf8').split(/\r?\n/u).entries()) {
    if (line.trim().startsWith('```')) { inCode = !inCode; continue }
    if (inCode || !line.trim() || /^\s*(?:\|?[-:| ]+|---+)\s*$/u.test(line)) continue
    const words = line.match(/[A-Za-z]{3,}/gu) || []
    if (words.length >= 3 && !hasChinese(line)) {
      findings.push(`${relative(repoRoot, path)}:${index + 1}`)
    }
  }
}

if (verifyDiff) {
  const changed = execFileSync('git', ['diff', '--no-renames', '--name-only', '-z', 'HEAD', '--', 'platform/labs'],
    { cwd: repoRoot, encoding: 'utf8' }).split('\0').filter(Boolean)
  for (const name of changed.filter(name => name.endsWith('/lab.yaml'))) {
    const currentPath = resolve(repoRoot, name)
    if (!existsSync(currentPath)) throw new Error(`Cannot verify removed lab definition: ${name}`)
    const before = yaml.load(execFileSync('git', ['show', `HEAD:${name}`],
      { cwd: repoRoot, encoding: 'utf8' }))
    const after = yaml.load(readFileSync(currentPath, 'utf8'))
    if (JSON.stringify(protectedData(before)) !== JSON.stringify(protectedData(after))) {
      throw new Error(`Protected lab configuration changed: ${name}`)
    }
  }
  console.log(`Verified protected fields in ${changed.filter(name => name.endsWith('/lab.yaml')).length} changed lab YAML files`)
}

const byFile = new Map()
for (const finding of findings) {
  const name = finding.split(':')[0]
  byFile.set(name, (byFile.get(name) || 0) + 1)
}
console.log(`Scanned ${yamlCount} lab.yaml and ${readmeCount} README.md files; ${findings.length} untranslated text candidates in ${byFile.size} files`)
console.log(`Matched ${displayOverrides} display-only Chinese title/description/objective translations; source YAML unchanged by this scan`)
if (coverage) {
  console.log('\nDisplay coverage by track (title + description + every objective):')
  for (const [track, stat] of [...trackStats].sort((a, b) => a[0].localeCompare(b[0]))) {
    console.log(`  ${track.padEnd(10)} ${String(stat.full).padStart(3)}/${String(stat.total).padEnd(3)} full `
      + `(${stat.inSource} in source, ${stat.overlay} overlay), ${stat.partial} partial`)
  }
  const full = [...trackStats.values()].reduce((sum, stat) => sum + stat.full, 0)
  console.log(`  ${'TOTAL'.padEnd(10)} ${String(full).padStart(3)}/${yamlCount} full`)
  console.log('  "full" = localized in the source file or fully covered by the display overlay.')
}
if (details) {
  for (const finding of findings) console.log(finding)
} else {
  for (const [name, count] of [...byFile].sort((a, b) => b[1] - a[1]).slice(0, 20)) {
    console.log(`${String(count).padStart(4)}  ${name}`)
  }
  if (byFile.size > 20) console.log(`... ${byFile.size - 20} more files (use --details)`)
}
if (strict && findings.length) process.exitCode = 1
