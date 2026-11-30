import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import test from 'node:test'
import yaml from 'js-yaml'
import { defensiveExerciseSlugs, localizeExerciseText as text } from '../src/locales/defensiveContent.mjs'

for (const slug of defensiveExerciseSlugs) {
  test(`${slug}: title, description and every source objective have a Chinese overlay`, () => {
    const { name, description, objectives } = yaml.load(readFileSync(new URL(`../../labs/Network/${slug}/lab.yaml`, import.meta.url), 'utf8'))
    assert.ok(objectives.length > 0)
    for (const original of [name, description, ...objectives]) {
      assert.match(text('zh-CN', slug, original), /\p{Script=Han}/u)
      assert.equal(text('en-US', slug, original), original)
      assert.equal(text('zh-CN', 'custom', original), original)
    }
    assert.equal(text('zh-CN', slug, 'Updated objective'), 'Updated objective')
  })
}
