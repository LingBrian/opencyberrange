// Regression: every learner-visible scenario must be Chinese in zh-CN.
// The lab detail page renders `scenario` directly, so it needs the overlay map.
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { globSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { dirname, resolve } from 'node:path'
import yaml from 'js-yaml'
import { scenarioCatalogs } from '../src/locales/scenarioContent.mjs'
import { localizeExerciseText } from '../src/locales/defensiveContent.mjs'

const here = dirname(fileURLToPath(import.meta.url))
const labsRoot = resolve(here, '../../labs')
const han = /[\u4e00-\u9fff]/u

const files = globSync('*/*/lab.yaml', { cwd: labsRoot })
assert.ok(files.length >= 100, `expected the lab catalogue, found ${files.length}`)

const untranslated = []
let covered = 0
for (const rel of files) {
  const doc = yaml.load(readFileSync(resolve(labsRoot, rel), 'utf8'))
  const scenario = doc?.scenario
  if (typeof scenario !== 'string' || !scenario.trim()) continue
  const slug = doc.slug || rel.replace(/\\/gu, '/').split('/')[1]
  if (han.test(scenario)) continue // already Chinese in the source file
  const entry = scenarioCatalogs.get(slug)?.get(scenario)
  if (typeof entry !== 'string' || !han.test(entry)) {
    untranslated.push(slug)
    continue
  }
  covered += 1
  assert.equal(localizeExerciseText('en-US', slug, scenario), scenario, `${slug}: English must be unchanged`)
  assert.equal(localizeExerciseText('zh-CN', slug, scenario), entry, `${slug}: zh-CN must use the overlay`)
}

assert.deepEqual(untranslated, [], `scenarios without a Chinese overlay: ${untranslated.slice(0, 5).join(', ')}`)
assert.ok(covered >= 100, `expected at least 100 overlaid scenarios, got ${covered}`)

// Unknown or edited text must fall back to the original, never to a stale string.
assert.equal(localizeExerciseText('zh-CN', 'linux-1-1-ssh-service-detection', 'Edited upstream text'), 'Edited upstream text')
assert.equal(localizeExerciseText('zh-CN', 'unknown-slug', 'Some text'), 'Some text')

// The detail panel must route the scenario through the overlay, not print raw YAML.
const view = readFileSync(resolve(here, '../src/views/TrackDetail.vue'), 'utf8')
assert.match(view, /renderScenario\(exerciseText\(activeLab\.lab,\s*activeLab\.lab\.scenario\)\)/u,
  'TrackDetail must localize lab.scenario before rendering')
assert.match(view, /\{\{\s*exerciseText\(lab,\s*lab\.scenario_brief\)\s*\}\}/u,
  'TrackDetail must localize lab.scenario_brief in the list')

console.log(`OK: ${covered} English scenarios resolve to Chinese in zh-CN and fall back safely`)
