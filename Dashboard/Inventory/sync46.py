"""Apply V46 to the existing V45 Sites worker."""
import json,sys
from pathlib import Path
p=Path(sys.argv[1])
s=p.read_text()
a=s.index('"<!doctype')
h,n=json.JSONDecoder().raw_decode(s[a:])
assert '7.9.72 · V45' in h and 'cloud=data.accounts;' in h
h=h.replace('7.9.72 · V45','7.9.73 · V46').replace('content="7.9.72"','content="7.9.73"')
h=h.replace('function allGear(accounts){',"""const verifiedGear=new Map()
function reconcileGear(a){
 const prev=verifiedGear.get(a.name)
 let g
 try{g=JSON.parse(a.gear)}catch{}
 const b=g?.bag, rows=b?.rows, ids=new Set()
 const valid=Number.isSafeInteger(g?.at)&&g.at>0&&Array.isArray(rows)&&
  (b.count===rows.length||(b.count===undefined&&rows.length>0))&&
  rows.every(r=>{
   if(!Number.isFinite(r?.pct)||r.pct<0||r.pct>100)return false
   if(r.uid){if(ids.has(String(r.uid)))return false;ids.add(String(r.uid))}
   return true
  })&&(!prev||prev.at<=g.at)
 if(valid){
  const lt=a.loadout?.lt,d=lt?.diagnostics
  const sync=d?.gearSnapshotAt===g.at?lt.receivedAt:d?.gearSyncedAt===g.at?d.gearLastSync:null
  verifiedGear.set(a.name,{at:g.at,gear:a.gear,sync:sync||(prev?.at===g.at?prev.sync:null)})
 }
 const v=verifiedGear.get(a.name)
 return {...a,gear:v?.gear,gearScan:v?.at,gearSync:v?.sync,gearRejected:!valid}
}
function paintGearTime(){
 const node=document.getElementById('gearFresh')
 if(!node)return
 const list=metricAccounts.filter(a=>a.gearScan)
 const at=list.length?Math.min(...list.map(a=>a.gearScan)):0
 const age=Date.now()/1000-at
 const fmt=t=>t?new Date(t*1000).toLocaleString('th-TH'):'—'
 const pending=metricAccounts.some(a=>a.gearRejected||a.loadout?.lt?.diagnostics?.gearIssue)
 node.textContent=(metricAccounts.length>1?'สแกนเก่าสุด '+list.length+'/'+metricAccounts.length:'สแกนเกียร์')+' · '+fmt(at)+(at&&age>900?' · ข้อมูลเก่า':'')+(pending?' · รอตรวจสอบ':'')
 node.style.color=!at?'#94a3b8':age>1800?'#ef4444':age>900||pending?'#eab308':''
 node.title=metricAccounts.map(a=>{
  const d=a.loadout?.lt?.diagnostics
  return a.name+' · ตรวจ '+fmt(d?.gearAttempt)+' · สแกนสำเร็จ '+fmt(a.gearScan)+' · Sync เกียร์ '+fmt(a.gearSync)+' · '+(d?.gearIssue||(a.gearRejected?'ข้อมูลไม่ครบหรือเก่ากว่าเดิม':''))
 }).join('\\n')
}
setInterval(paintGearTime,60000)
function allGear(accounts){""").replace('cloud=data.accounts;','cloud=data.accounts.map(reconcileGear);')
old="el(heading,'small',num(gear.length)+' ชิ้น')"
assert old in h
h=h.replace(old,"""el(heading,'small',hasGear?num(gear.length)+' ชิ้น':'—')
 el(heading,'small','').id='gearFresh'
 paintGearTime()""")
s=s[:a]+json.dumps(h,ensure_ascii=False)+s[a+n:]
p.write_text(s.replace("'7.9.72'].includes","'7.9.72','7.9.73'].includes"))
