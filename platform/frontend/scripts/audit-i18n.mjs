// Inventory remaining English text in Vue templates. Review results manually:
// command examples, protocol fields and product names should not be translated.
import { readFileSync, readdirSync } from 'node:fs'
import { resolve, relative, dirname } from 'node:path'
import { fileURLToPath } from 'node:url'
import { parse } from '@vue/compiler-sfc'

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../src')
const findings = []
const details = process.argv.includes('--details')
const fileFilter = process.argv.find(arg => arg.startsWith('--file='))?.slice('--file='.length)
function walkFiles(dir) {
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const path = resolve(dir, entry.name)
    if (entry.isDirectory()) walkFiles(path)
    else if (entry.name.endsWith('.vue')) scan(path)
  }
}
function scan(file) {
  if (fileFilter && !relative(root, file).replaceAll('\\', '/').includes(fileFilter)) return
  const { descriptor } = parse(readFileSync(file, 'utf8'), { filename: file })
  if (!descriptor.template?.ast) return
  let count = 0
  function visit(node, inCode = false) {
    if (!node) return
    const code = inCode || ['code', 'pre'].includes(node.tag)
    if (node.type === 2 && !code && /[A-Za-z]{3,}/.test(node.content.trim())) {
      count++
      if (details) console.log(`${relative(root, file)}:${node.loc.start.line} text ${node.content.trim().replaceAll(/\s+/g, ' ')}`)
    }
    for (const prop of node.props || []) {
      if (prop.type === 6 && ['title', 'placeholder', 'aria-label'].includes(prop.name) &&
          /[A-Za-z]{3,}/.test(prop.value?.content || '')) {
        count++
        if (details) console.log(`${relative(root, file)}:${prop.loc.start.line} ${prop.name} ${prop.value.content}`)
      }
    }
    for (const child of node.children || []) visit(child, code)
    for (const branch of node.branches || []) visit(branch, code)
  }
  visit(descriptor.template.ast)
  if (count) findings.push({ file: relative(root, file), count })
}
walkFiles(root)
findings.sort((a, b) => b.count - a.count)
for (const row of findings) console.log(`${String(row.count).padStart(4)}  ${row.file}`)
console.log(`${findings.reduce((n, row) => n + row.count, 0)} candidate template strings across ${findings.length} files`)
