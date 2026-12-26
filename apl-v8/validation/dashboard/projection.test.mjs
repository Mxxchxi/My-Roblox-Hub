import { test } from 'node:test';
import assert from 'node:assert/strict';
import { project, modeSelection, snapshotRate, legacyRate } from './projection.mjs';
const end=1800000000, name='Player', id='123';
const history=()=>({schema:1,account:name,userId:id,at:end,gap:1800,
  samples:Array.from({length:21},(_,i)=>({at:end-(20-i)*900,counts:{g123:i+1}}))});
test('only selected main modes are shown',()=>{
 for(const [mode,label] of [['Raid','Raid · Twin Devils'],['Story','Story · 2-5'],['Infinity','Infinity'],['OFF','OFF']]){
  const raw={account:name,mode,boss:'Twin Devils',difficulty:'ABYSS',stage:'2-5',world:1,auto:mode!=='OFF',bossRush:true,worldBoss:true};
  assert.equal(modeSelection(raw,name).label,label);
 }
 assert.equal(modeSelection({account:name,mode:'Boss Rush',auto:true},name),null);
 assert.equal(modeSelection({account:'Other',mode:'OFF',auto:false},name),null);
});
test('sidecars stay hidden and join by exact account',()=>{
 const accounts={Player:{seen:end*1000},Other:{seen:end*1000},
  __pm__123:{seen:end*1000,gear:JSON.stringify({account:name,mode:'OFF',auto:false})},
  __v8g__123:{seen:end*1000,gear:JSON.stringify(history())}};
 const rows=project(accounts,end*1000);
 assert.equal(rows.length,2);assert.equal(rows[0].mainMode.mode,'OFF');
 assert.equal(rows[0].rate.status,'full');assert.equal(rows[1].mainMode,null);
});
test('continuous five-hour snapshots show observed increases only',()=>{
 const r=snapshotRate(history(),name,id,end);
 assert.equal(r.status,'full');assert.equal(r.observedIncrease,20);
 assert.equal(r.observedIncreasePerHour,4);assert.equal(r.confirmedDropRate,null);
});
test('partial, stale, gaps, future and invalid samples never claim full rate',()=>{
 let h=history();h.samples=h.samples.slice(10);
 assert.equal(snapshotRate(h,name,id,end).status,'partial');
 assert.equal(snapshotRate(h,name,id,end+1801).status,'stale');
 h=history();h.samples.splice(5,3);
 assert.equal(snapshotRate(h,name,id,end).status,'partial');
 h=history();h.samples[1].at=h.samples[0].at;
 assert.equal(snapshotRate(h,name,id,end).status,'unavailable');
 assert.equal(snapshotRate(history(),name,id,end-1).status,'unavailable');
});
test('boundary changes are uncertain and upgrades do not create gains',()=>{
 let h=history();h.samples[0].at-=100;
 assert.equal(snapshotRate(h,name,id,end).status,'partial');
 h=history();h.samples.forEach(s=>s.counts={g123:1});
 assert.equal(snapshotRate(h,name,id,end).observedIncreasePerHour,0);
});
test('legacy ledger uses observed intervals and rejects duplicates',()=>{
 const h={account:name,at:end,since:end-18000,gap:3600,events:[['g123',end,2,end-900,'a']]};
 assert.equal(legacyRate(h,name,end).observedIncreasePerHour,0.4);
 h.events.push(h.events[0]);assert.equal(legacyRate(h,name,end).status,'unavailable');
});
test('actual Lua development payload projects into the dashboard',async()=>{
 const {execFileSync}=await import('node:child_process');
 const p=JSON.parse(execFileSync('python3',['tools/run_lua.py','validation/firebase/emit_phase61.lua'],{encoding:'utf8'}));
 const patch={...p.mode,...p.gear}, now=Date.now(), accounts={TestPlayer:{seen:now}};
 for(const [path,value] of Object.entries(patch)){
  if(!/^accounts\/[^/]+$/.test(path)) continue;
  accounts[path.split('/')[1]]={...value,seen:now};
 }
 const [row]=project(accounts,now);
 assert.equal(row.mainMode.label,'Raid · Twin Devils');
 assert.equal(row.rate.status,'full');assert.equal(row.rate.observedIncreasePerHour,4);
 assert.equal(row.rate.confirmedDropRate,null);
});
test('replacements do not count as drops',()=>{
 const h=history();h.samples.forEach((s,i)=>s.counts=i<10?{g123:2}:{g456:2});
 assert.equal(snapshotRate(h,name,id,end).observedIncreasePerHour,0);
});
test('existing worker API ISO timestamps and sidecars are accepted',async()=>{
 const {projectWorkerResponse}=await import('./projection.mjs');
 const seen=new Date(end*1000).toISOString();
 const result=projectWorkerResponse({accounts:[
  {name,seen,items:{Ore:{v:2}}},
  {name:'__pm__123',seen,gear:JSON.stringify({account:name,mode:'Infinity',auto:true})}
 ],history:[]},end*1000);
 assert.equal(result.accounts.length,1);
 assert.equal(result.accounts[0].mainMode.label,'Infinity');
 assert.equal(result.accounts[0].items.Ore.v,2);
});
