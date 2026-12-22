// Use account names, never volatile db indexes, in persisted preferences.
const orderRoot=$('live'),resetAccounts=$('resetAccounts')
let pref={names:[],rev:0},orderKey='',writing=false,dragAccount=null,latestUsers=[],orderEpoch=0
const validOrder=a=>Array.isArray(a)&&a.every(n=>typeof n==='string')&&new Set(a).size===a.length
let loadedOrder=false
const scopeHint=document.querySelector('meta[name="apl-order"]')?.content
if(scopeHint){
 orderKey='apl-order-v1-'+scopeHint
 try{
  const cached=JSON.parse(localStorage.getItem(orderKey))
  if(validOrder(cached?.names)&&Number.isSafeInteger(cached.rev))pref=cached
 }catch{}
}
function cacheOrder(){
 try{if(orderKey)localStorage.setItem(orderKey,JSON.stringify(pref))}catch{}
}
function orderStatus(text){
 resetAccounts.title='คืนลำดับตามชื่อ · '+text
 $('sidebarSaveState').textContent=text
}
function acceptOrder(remote,epoch){
 if(!remote||epoch!==orderEpoch||writing)return
 loadedOrder=true
 const key='apl-order-v1-'+remote.scope
 if(key!==orderKey){
  orderKey=key
  let cached
  try{cached=JSON.parse(localStorage.getItem(key))}catch{}
  pref=cached&&validOrder(cached.names)&&cached.rev===remote.rev?cached:{names:[],rev:0}
 }
 if(remote.rev>pref.rev||!pref.pending){
  pref={names:remote.names,rev:remote.rev}
  cacheOrder()
  orderStatus('')
 }else if(pref.pending)flushOrder()
}
async function flushOrder(){
 if(writing||!orderKey||!pref.pending)return
 writing=true
 orderStatus('กำลังบันทึก')
 try{
  while(pref.pending){
   const sent=pref.names
   const r=await fetch('/api/account-order',{method:'POST',headers:{'Content-Type':'application/json','x-apl-order':'1'},body:JSON.stringify({names:sent,rev:pref.rev}),signal:AbortSignal.timeout(12000)})
   if(!r.ok&&r.status!==409)throw Error()
   const data=await r.json()
   if(!validOrder(data.names)||!Number.isSafeInteger(data.rev))throw Error()
   if(r.status===409){
    pref={names:data.names,rev:data.rev}
    cacheOrder();orderStatus('ใช้ลำดับล่าสุดจากเครื่องอื่น');sidebar(latestUsers);break
   }
   pref.rev=data.rev
   pref.pending=sent!==pref.names
   cacheOrder()
   if(!pref.pending)orderStatus('')
  }
 }catch{orderStatus('ยังไม่ซิงก์ · ลองอีกครั้งเมื่อรีเฟรช')}
 finally{writing=false;orderEpoch++}
}
function setOrder(names){
 if(!orderKey||JSON.stringify(names)===JSON.stringify(pref.names))return
 orderEpoch++
 pref.names=names;pref.pending=true;cacheOrder();flushOrder()
}
function accountRows(users){
 const names=users.map(u=>lower(u.a.name))
 const known=new Set(pref.names)
 const next=pref.names.concat(names.filter(n=>!known.has(n)))
 if(loadedOrder&&orderKey&&next.length!==pref.names.length&&!failure)setOrder(next)
 const ranks=new Map(next.map((n,i)=>[n,i]))
 return [...users].sort((a,b)=>ranks.get(lower(a.a.name))-ranks.get(lower(b.a.name)))
}
resetAccounts.onclick=()=>{
 setOrder(latestUsers.map(u=>lower(u.a.name)))
 sidebar(latestUsers);orderRoot.scrollTop=0
}
function moveAccount(name,before){
 const names=pref.names.filter(n=>n!==name)
 const i=names.indexOf(before)
 names.splice(i<0?names.length:i,0,name)
 setOrder(names)
}
function bindGrip(row,name){
 row.dataset.account=name
 const grip=el(row,'span','⠿','accountGrip')
 grip.title='ลากเพื่อจัดลำดับ · Alt + ↑ / ↓'
 grip.setAttribute('aria-hidden','true')
 grip.onclick=e=>e.stopPropagation()
 row.onkeydown=e=>{
  if(!e.altKey||!['ArrowUp','ArrowDown'].includes(e.key))return
  e.preventDefault()
  const list=[...orderRoot.querySelectorAll('[data-account]')].map(r=>r.dataset.account)
  const pos=list.indexOf(name),up=e.key==='ArrowUp'
  if(up?pos===0:pos===list.length-1)return
  moveAccount(name,list[pos+(up?-1:2)])
  sidebar(latestUsers)
  orderRoot.children[pos+(up?0:2)].focus()
 }
 grip.onpointerdown=e=>{
  if(!orderKey||dragAccount||!e.isPrimary||e.button!==0)return
  e.preventDefault();e.stopPropagation()
  grip.setPointerCapture(e.pointerId)
  const rows=[...orderRoot.querySelectorAll('[data-account]')].filter(r=>r!==row)
  const start=e.clientY
  let y=start,frame,marker,before,active=false
  dragAccount=row
  function paint(){
   const box=orderRoot.getBoundingClientRect(),top=orderRoot.firstElementChild.getBoundingClientRect().bottom
   const speed=y<top+22?-Math.min(12,(top+22-y)/1.5):y>box.bottom-22?Math.min(12,(y-box.bottom+22)/1.5):0
   if(speed)orderRoot.scrollTop+=speed
   before=rows.find(r=>{const b=r.getBoundingClientRect();return y<b.top+b.height/2})
   marker?.classList.remove('insertTop','insertBottom')
   marker=before||rows.at(-1)
   marker?.classList.add(before?'insertTop':'insertBottom')
   if(speed)frame=requestAnimationFrame(paint)
  }
  grip.onpointermove=m=>{
   if(m.pointerId!==e.pointerId)return
   y=m.clientY
   if(!active&&Math.abs(y-start)<4)return
   active=true;row.classList.add('moving')
   cancelAnimationFrame(frame);paint()
  }
  function finish(m){
   if(m.pointerId!==e.pointerId||dragAccount!==row)return
   cancelAnimationFrame(frame)
   grip.onpointermove=grip.onpointerup=grip.onpointercancel=grip.onlostpointercapture=null
   if(active&&m.type==='pointerup')moveAccount(name,before?.dataset.account)
   dragAccount=null
   sidebar(latestUsers)
  }
  grip.onpointerup=grip.onpointercancel=grip.onlostpointercapture=finish
 }
}
