// Keep APT mirror hooks in lab Dockerfiles in sync. Run with --write to update.
import { readdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'

const root = new URL('../', import.meta.url).pathname.replace(/^\/(?=[A-Za-z]:)/, '')
const files = []
function walk(dir) {
  for (const item of readdirSync(dir, { withFileTypes: true })) {
    if (item.name === '.git' || item.name === 'node_modules') continue
    const path = join(dir, item.name)
    if (item.isDirectory()) walk(path)
    else if (item.name === 'Dockerfile') files.push(path)
  }
}
walk(root)
let changed = 0
for (const file of files) {
  const original = readFileSync(file, 'utf8')
  if (!/apt(?:-get)?\s+update/.test(original) || original.includes('OCR_APT_MIRROR_HOOK')) continue
  const base = original.match(/^FROM\s+(\S+)/m)?.[1] || ''
  const distro = /^ubuntu:/.test(base) ? 'ubuntu' :
    /^kalilinux\//.test(base) ? 'kali' : /^(python:|debian:)/.test(base) ? 'debian' : ''
  if (!distro) continue
  const nl = original.includes('\r\n') ? '\r\n' : '\n'
  const arg = `ARG APT_MIRROR_URL${nl}`
  const replacements = distro === 'ubuntu'
    ? ['archive.ubuntu.com/ubuntu', 'security.ubuntu.com/ubuntu', 'ports.ubuntu.com/ubuntu-ports']
    : distro === 'debian' ? ['deb.debian.org/debian'] : ['http.kali.org/kali']
  const expr = replacements.flatMap(host => ['http', 'https'].map(proto =>
    distro === 'debian'
      ? `s@${proto}://${host}\\([[:space:]]\\|$\\)@\${APT_MIRROR_URL}\\1@g`
      : `s@${proto}://${host}@\${APT_MIRROR_URL}@g`)).join(';')
  const hook = `# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.${nl}` +
    `RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \\( -name '*.list' -o -name '*.sources' \\) -exec sed -i "${expr}" {} +; fi${nl}`
  const updated = original.replace(/^(FROM\s+[^\r\n]+\r?\n)/m, `$1${arg}${hook}`)
  if (process.argv.includes('--write')) writeFileSync(file, updated)
  changed++
}
console.log(`${changed} Dockerfiles ${process.argv.includes('--write') ? 'updated' : 'need updates'}`)
if (changed && !process.argv.includes('--write')) process.exitCode = 1
