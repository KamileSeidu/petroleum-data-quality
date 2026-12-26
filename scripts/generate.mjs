import { mkdirSync, writeFileSync, existsSync } from 'node:fs'
import { resolve, join } from 'node:path'
import assert from 'node:assert/strict'

// All figures, branch codes and business assumptions are synthetic.
// Store currency in pesewas and volumes in whole litres to avoid fractional rounding.
const seed = 22122026
let state = seed
const draw = n => {
  state = (Math.imul(1664525, state) + 1013904223) >>> 0
  return Math.floor(state * n / 4294967296)
}
const pad = (n, size = 2) => String(n).padStart(size, '0')
const money = n => Math.floor(n / 100) + '.' + pad(n % 100)
const output = resolve(process.argv[2] ?? 'regenerated')
if (existsSync(output)) throw new Error('Choose a new folder to avoid overwriting an existing run.')
const sources = {}
function table(name, fields) {
  const rows = []
  sources[name] = { fields: fields.split(' '), rows }
  return rows
}
const stations = table('stations', 'station_id town area_name')
const rates = table('rates', 'month_id product_id unit_price_ghs unit_cost_ghs')
const aliases = table('sku_map', 'input_code product_id')
const calendar = table('calendar', 'sale_day month_id')
const targets = table('targets', 'month_id station_id product_id target_litres')
const deliveries = table('deliveries', 'delivery_id station_id product_id promised_on received_on sent_litres received_litres')
const inventory = table('inventory', 'month_id station_id product_id opening_litres closing_litres')
const sales = table('sales_raw', 'source_row sale_id sold_on station_raw product_raw litres_raw price_ghs amount_raw')
const cities = [['Tema','Greater Accra'],['Accra','Greater Accra'],['Kumasi','Ashanti'],
  ['Tamale','Northern'],['Wa','Upper West'],['Takoradi','Western'],['Koforidua','Eastern'],['Sunyani','Bono']]
cities.forEach(([city,area],i) => stations.push(['S'+pad(i+1),city,area]))
const products = ['PMS','AGO']
aliases.push(['PMS','PMS'],['PETROL','PMS'],['AGO','AGO'],['DIESEL','AGO'])
const stock = new Map()
const controls = []
const iso = (m,day) => new Date(Date.UTC(2025,m,day)).toISOString().slice(0,10)
let tx = 0
let shipment = 0
const season = [98,94,101,106,99,98,95,93,104,102,108,116]
const shiftWeight = [0.52,1.29,1.43,0.76]
for(let m = 0; m < 12; m++) {
  const days = new Date(Date.UTC(2025,m+1,0)).getUTCDate()
  const month = iso(m,1).slice(0,7)
  for(let d = 1; d <= days; d++) calendar.push([iso(m,d),month])
  for(const [pi,code] of products.entries()) {
    const price = [1350,1390,1420,1370,1300,1290,1340,1360,1400,1430,1400,1380][m] + pi*65
    const cost = price - (pi?90:75) - draw(30)
    rates.push([month,code,money(price),money(cost)])
    for(const [i,[id]] of stations.entries()) {
      const base = [540,510,490,350,290,410,320,305][i] * (pi ? (i===0 || i===5 ? 1.15 : 0.74) : 1)
      const key = id + code
      const open = stock.get(key) ?? (19000 + draw(1900))
      let balance = open
      const target = Math.round(base * 4 * days * (0.96 + draw(12)/100))
      targets.push([month,id,code,target])
      for (let d=1; d<=days; d++) {
        const day = iso(m,d)
        if(balance < 13000) {
          const sent = 16500 + 500*draw(5)
          const received = sent - (draw(25)===0 ? 10+draw(55) : 0)
          const late = draw(100)<(i===3 || i===4 ? 31:12) ? 1+draw(2) : 0
          deliveries.push(['D'+pad(++shipment,5),id,code,iso(m,d-late),day,sent,received])
          balance += received
        }
        const isSunday = new Date(day+'T00:00:00Z').getUTCDay()===0
        const local = i===4 && m>=6 ? 0.88 : i===0 && pi ? 1.12 : 1
        for(const w of shiftWeight) {
          const qty = Math.round(base*w*season[m]/100*local*(isSunday?0.8:1)*(0.77+draw(47)/100))
          balance -= qty
          sales.push([++tx,'TX'+pad(tx,6),day,id,code,String(qty),money(price),money(price*qty)])
        }
        assert(balance>0 && balance<35000)
      }
      const physicalAdjustment = draw(17)===0 ? -(5+draw(75)) : 0
      balance += physicalAdjustment
      stock.set(key,balance)
      inventory.push([month,id,code,open,balance])
      controls.push([month,id,code,physicalAdjustment])
    }
  }
}
// Keep defects disjoint and duplicate clean originals only.
const positions = Array.from(sales.keys())
for(let i=positions.length-1; i>0; i--) {
  const j=draw(i+1)
  ;[positions[i],positions[j]]=[positions[j],positions[i]]
}
const expected=[]
function inject(n,label,action,edit) {
  for(let k=0;k<n;k++) {
    const r=sales[positions.pop()]
    edit(r)
    expected.push([r[0],r[1],label,action])
  }
}
inject(200,'ALIAS','NORMALISE',r=>{r[4]= r[4]==='PMS'?' petrol ':'Diesel '})
inject(120,'UNIT','NORMALISE',r=>{r[5]+=' L'})
inject(80,'BAD_DATE','HOLD',r=>{r[2]=r[2].slice(0,8)+'32'})
inject(60,'MISSING_STATION','HOLD',r=>{r[3]=''})
inject(60,'UNKNOWN_STATION','HOLD',r=>{r[3]='S99'})
inject(60,'BAD_AMOUNT','HOLD',r=>{r[7]=money(Number(r[5])*Math.round(Number(r[6])*100)+1250)})
inject(40,'BLANK_AMOUNT','HOLD',r=>{r[7]=''})
inject(40,'BAD_VOLUME','HOLD',r=>{r[5]='0'})
for (let n=0;n<240;n++) {
  const r = [...sales[positions.pop()]]
  r[0]=++tx
  sales.push(r)
  expected.push([r[0],r[1],'DUPLICATE','EXCLUDE'])
}
expected.sort((a,b)=>a[0]-b[0])
const csv = (keys,rows) => [keys,...rows].map(row=>row.map(v=>{
  const s=String(v)
  assert(!/[",\r\n]/.test(s),'This simple exporter accepts single-line fields without commas or quotes.')
  return s
}).join(',')).join('\r\n')+'\r\n'
const save = (file,data) => writeFileSync(join(output,file),data,'utf8')
for(const dir of ['raw','checks','mysql']) mkdirSync(join(output,dir),{recursive:true})
const sql = ["-- Synthetic data. Select a new, empty schema first. Run once.",
  "-- No LOAD DATA permissions or server file paths required."]
const quote = value => {
  const s=String(value)
  assert(/^[a-zA-Z0-9 .-]*$/.test(s))
  return "'" + s + "'"
}
for(const [name,{fields,rows}] of Object.entries(sources)) {
  save('raw/'+name+'.csv',csv(fields,rows))
  const defs = fields.map((field,j)=>{
    const type = ['source_row','opening_litres','closing_litres','target_litres','sent_litres','received_litres'].includes(field)
      ? 'INT' : ['unit_price_ghs','unit_cost_ghs'].includes(field) ? 'DECIMAL(10,2)' : 'VARCHAR(40)'
    return '  '+field+' '+type+' NOT NULL'
  })
  const key = {stations:'station_id',rates:'month_id,product_id',sku_map:'input_code',calendar:'sale_day',
    targets:'month_id,station_id,product_id',inventory:'month_id,station_id,product_id',
    deliveries:'delivery_id',sales_raw:'source_row'}[name]
  sql.push('CREATE TABLE '+name+' (\n'+defs.join(',\n')+',\n  PRIMARY KEY ('+key+')\n);')
}
sql.push('START TRANSACTION;')
for(const [name,{rows}] of Object.entries(sources)) {
  for(let i=0;i<rows.length;i+=250) {
    sql.push('INSERT INTO '+name+' VALUES\n'+rows.slice(i,i+250).map(r=>'('+r.map(quote).join(',')+')').join(',\n')+';')
  }
}
sql.push('COMMIT;')
save('mysql/01_inputs.sql',sql.join('\n')+'\n')
save('checks/sales_labels.csv',csv(['source_row','sale_id','reason','disposition'],expected))
save('checks/stock_adjustments.csv',csv(['month_id','station_id','product_id','physical_adjustment_litres'],controls))
const totals=Object.fromEntries(Object.entries(sources).map(([name,t])=>[name,t.rows.length]))
save('checks/counts.json',JSON.stringify({seed,totals,altered_sales_rows:expected.length},null,2)+'\n')
console.log(totals)
