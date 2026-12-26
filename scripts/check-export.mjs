import { readFileSync } from 'node:fs'
import assert from 'node:assert/strict'
import { fileURLToPath } from 'node:url'
const root = fileURLToPath(new URL('../inputs/',import.meta.url))
const load = file => readFileSync(file,'utf8').replace(/^\uFEFF/,'').trimEnd()
  .split(/\r?\n/).map(line=>line.split(',').map(t=>t.replace(/^"(.*)"$/,'$1')))
const [header,...raw]=load(root+'raw/sales_raw.csv')
const [, ...labels]=load(root+'checks/sales_labels.csv')
const known = new Map(raw.map(([row,tx])=>[row,[tx,'CLEAN','RETAIN']]))
for(const [row,tx,reason,action] of labels) known.set(row,[tx,reason,action])
if(!process.argv[2]) throw Error('Use node scripts/check-export.mjs path/to/review.csv')
const [names,...audit]=load(process.argv[2])
assert.deepEqual(names,['source_row','sale_id','reason','disposition'],'Check export order, headers and comma delimiter')
const wrong=[]
for(const [row,...actual] of audit) {
  const expected=known.get(row)
  if(!expected || actual.length!==3 || expected.some((v,i)=>v!==actual[i])) wrong.push(row)
  known.delete(row)
}
console.log({tested:audit.length,missing:known.size,wrongOrRepeated:wrong.length,firstTenMismatches:wrong.slice(0,10)})
if(known.size||wrong.length)process.exitCode=1
else console.log('PASS. All source rows and classifications match the fixed synthetic test data.')
