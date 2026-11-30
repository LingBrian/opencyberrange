import assert from 'node:assert/strict'
import test from 'node:test'
import { apiTimestamp } from '../src/utils/apiTimestamp.mjs'
import { courseWindow } from '../src/utils/courseWindow.mjs'

for (const zone of ['Asia/Shanghai', 'UTC', 'America/Chicago']) {
  test(`API time and course window boundaries in ${zone}`, () => {
    const previous = process.env.TZ
    try {
      process.env.TZ = zone
      const now = Date.UTC(2026, 10, 1, 6, 30)
      for (const value of ['2026-11-01T06:30:00Z', '2026-11-01 06:30:00', '2026-11-01T14:30:00+08:00', '2026-11-01T01:30:00-05:00']) {
        assert.equal(apiTimestamp(value), now)
        assert.equal(courseWindow({ start_date: value, end_date: value }, now), 'active')
      }
      assert.equal(courseWindow({ end_date: null }, now), 'active')
      assert.equal(courseWindow({ start_date: '2026-11-01T01:30:00-06:00' }, now), 'upcoming')
      assert.equal(courseWindow({ end_date: '2026-11-01T06:29:59.999999' }, now), 'ended')
      assert.ok(Number.isNaN(apiTimestamp('not a date')))
    } finally {
      if (previous === undefined) delete process.env.TZ
      else process.env.TZ = previous
    }
  })
}
