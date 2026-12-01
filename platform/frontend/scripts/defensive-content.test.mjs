import assert from 'node:assert/strict'
import { readFileSync, readdirSync } from 'node:fs'
import test from 'node:test'
import yaml from 'js-yaml'
import { defensiveExerciseSlugs, matchesExerciseSearch, localizeExerciseText as text } from '../src/locales/defensiveContent.mjs'

for (const slug of defensiveExerciseSlugs) {
  test(`${slug}: title, description and every source objective have a Chinese overlay`, () => {
    const { name, description, objectives } = yaml.load(readFileSync(new URL(`../../labs/Network/${slug}/lab.yaml`, import.meta.url), 'utf8'))
    const item = { slug, name, description, display_name: '教师自定义名称' }
    for (const query of [text('zh-CN', slug, description), name.toUpperCase(), item.display_name]) {
      assert.ok(matchesExerciseSearch('zh-CN', item, ` ${query} `))
    }
    assert.equal(matchesExerciseSearch('zh-CN', { ...item, description: 'Customized' }, text('zh-CN', slug, description)), false)
    // A lab may legitimately declare no objectives; every declared one must
    // still carry a Chinese overlay.
    assert.ok(Array.isArray(objectives ?? []))
    for (const original of [name, description, ...(objectives ?? [])]) {
      assert.match(text('zh-CN', slug, original), /\p{Script=Han}/u)
      assert.equal(text('en-US', slug, original), original)
      assert.equal(text('zh-CN', 'custom', original), original)
    }
    assert.equal(text('zh-CN', slug, 'Updated objective'), 'Updated objective')
  })
}

test('every Network track lab has a registered Chinese overlay', () => {
  const root = new URL('../../labs/Network/', import.meta.url)
  const dirs = readdirSync(root, { withFileTypes: true }).filter(e => e.isDirectory()).map(e => e.name)
  assert.ok(dirs.length > 0)
  const missing = dirs.filter(name => {
    const lab = yaml.load(readFileSync(new URL(`${name}/lab.yaml`, root), 'utf8'))
    const slug = lab.slug || name
    return [lab.name, lab.description, ...(lab.objectives || [])]
      .some(value => typeof value === 'string' && value.trim() && text('zh-CN', slug, value) === value)
  })
  assert.deepEqual(missing, [], `Network labs without a full Chinese overlay: ${missing.join(', ')}`)
})
