import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import test from 'node:test'
import yaml from 'js-yaml'
import { localizeExerciseText as text } from '../src/locales/defensiveContent.mjs'

for (const slug of ['network-1-2-http-traffic-analysis', 'network-1-2-log-correlation', 'network-1-4-failed-login-analysis']) {
  test(`${slug}: title and every source objective have a Chinese overlay`, () => {
    const { name, objectives } = yaml.load(readFileSync(new URL(`../../labs/Network/${slug}/lab.yaml`, import.meta.url), 'utf8'))
    assert.ok(objectives.length > 0)
    for (const original of [name, ...objectives]) {
      assert.match(text('zh-CN', slug, original), /\p{Script=Han}/u)
      assert.equal(text('en-US', slug, original), original)
      assert.equal(text('zh-CN', 'custom', original), original)
    }
    assert.equal(text('zh-CN', slug, 'Updated objective'), 'Updated objective')
  })
}
