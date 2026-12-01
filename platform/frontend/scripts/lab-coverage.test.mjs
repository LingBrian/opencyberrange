// Regression: coverage must count labs already Chinese in the source file.
// Overlay-only counting previously reported the fully translated Web track as 0.
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { fileURLToPath } from 'node:url'
import { dirname, resolve } from 'node:path'

const here = dirname(fileURLToPath(import.meta.url))
const script = resolve(here, 'audit-lab-i18n.mjs')

let output = ''
try {
  output = execFileSync(process.execPath, [script, '--coverage'], { encoding: 'utf8' })
} catch (error) {
  // The audit exits non-zero while untranslated candidates remain.
  output = String(error.stdout || '')
}
assert.match(output, /Display coverage by track/)

const rows = new Map()
for (const line of output.split(/\r?\n/u)) {
  const match = line.match(/^\s{2}(\w+)\s+(\d+)\/(\d+)\s+full \((\d+) in source, (\d+) overlay\), (\d+) partial$/u)
  if (match) {
    const [, track, full, total, inSource, overlay, partial] = match
    rows.set(track, { full: +full, total: +total, inSource: +inSource, overlay: +overlay, partial: +partial })
  }
}
assert.ok(rows.size >= 4, `expected per-track rows, got ${rows.size}`)
for (const [track, row] of rows) {
  assert.ok(row.full <= row.total, `${track}: full exceeds total`)
  // full may be less than inSource + overlay only when a lab has both.
  assert.ok(row.full <= row.inSource + row.overlay, `${track}: full must not exceed the two sources`)
  assert.ok(row.full + row.partial <= row.total, `${track}: statuses exceed total`)
}
assert.ok(rows.has('Web'), 'Web track missing from report')
assert.equal(rows.get('Web').full, rows.get('Web').total, 'Web is translated in source and must count as full')
assert.ok(rows.get('Web').inSource > 0, 'Web coverage must be attributed to the source file, not the overlay')
console.log('OK: coverage counts in-source Chinese labs and keeps per-track totals consistent')
