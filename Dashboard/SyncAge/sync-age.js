// Only use server-confirmed accounts/<name>/seen values from the current snapshot.
function paintSyncAge(){
 const box=$('stamp')
 if(!box)return
 const now=Date.now(),list=aggregate?cloud:cloud.filter(a=>db[idx]&&lower(a.name)===lower(db[idx].name))
 let newest,oldest
 for(const a of list){
  const t=Date.parse(a.seen)
  if(!Number.isFinite(t)||t<=0)continue
  if(!newest||t>newest.t)newest={t,name:a.name}
  if(!oldest||t<oldest.t)oldest={t,name:a.name}
 }
 const age=t=>Math.max(0,Math.floor((now-t)/60000))
 const ago=t=>age(t)===0?'เมื่อสักครู่':age(t)+' นาทีที่แล้ว'
 const minutes=newest?age(newest.t):null
 const current=list[0]
 const status=aggregate?'ออนไลน์ '+list.filter(online).length+' บัญชี':current?(online(current)?'ออนไลน์':'ออฟไลน์'):'ข้อมูลในเครื่อง'
 const detail=aggregate?'รวมยอดล่าสุดที่มีข้อมูล':current?.seen?new Date(current.seen).toLocaleString('th-TH'):''
 const pity=!aggregate&&current?.items?.Pity?' · Pity '+num(current.items.Pity.v):''
 box.replaceChildren()
 const prefix=el(box,'span',status+(detail?' · '+detail:'')+pity,'syncStatus')
 prefix.title=prefix.textContent
 const label=el(box,'span',newest?'Sync ล่าสุด: '+ago(newest.t):'ยังไม่ Sync','syncAge')
 label.style.color=minutes===null?'#a1a7b9':minutes<15?'#60df9a':minutes<30?'#ffda69':'#ff7d87'
 label.title=!newest?'ยังไม่ Sync':(aggregate?'Sync เก่าที่สุด: '+oldest.name+' · '+ago(oldest.t)+' · ':'')+new Date(oldest.t).toLocaleString('th-TH')
}
