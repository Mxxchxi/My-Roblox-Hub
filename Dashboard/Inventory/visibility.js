// Persist exclusions only. A newly catalogued item starts visible.
let hiddenStock=new Set(),stockRev=0,stockEpoch=0,stockSaving=false,stockPending=false,stockLoaded=false
const stockScope=document.querySelector('meta[name="apl-order"]')?.content
let stockKey=stockScope?'apl-hidden-v1-'+stockScope:''
const stockState=$('stockState')
function cacheStock(){
 try{if(stockKey)localStorage.setItem(stockKey,JSON.stringify({names:[...hiddenStock],rev:stockRev,pending:stockPending}))}catch{}
}
function loadStock(){
 try{
  const x=JSON.parse(localStorage.getItem(stockKey))
  if(Array.isArray(x?.names)&&Number.isSafeInteger(x.rev)){
   hiddenStock=new Set(x.names.filter(n=>stockTypes.has(n)));stockRev=x.rev;stockPending=!!x.pending
  }
 }catch{}
}
if(stockKey)loadStock()
function showSelection(){
 const n=stockTypes.size-hiddenStock.size
 $('stockCount').textContent='แสดง '+n+' / '+stockTypes.size
 $('stockOpen').textContent='แสดง / ซ่อน · '+n
 for(const input of $('stockOptions').querySelectorAll('input'))input.checked=!hiddenStock.has(input.value)
}
function acceptStock(remote,epoch){
 if(!remote||stockSaving||epoch!==stockEpoch||!Array.isArray(remote.names)||!Number.isSafeInteger(remote.rev))return
 const key='apl-hidden-v1-'+remote.scope
 if(stockKey!==key){stockKey=key;loadStock()}
 stockLoaded=true
 if(stockPending&&remote.rev===stockRev){saveStock();return}
 if(stockRev>remote.rev)return
 hiddenStock=new Set(remote.names.filter(n=>stockTypes.has(n)))
 stockRev=remote.rev;stockPending=false;cacheStock();showSelection();stockState.textContent=''
}
async function saveStock(){
 if(stockSaving||!stockPending)return
 if(!stockLoaded){stockState.textContent='รอซิงก์';return}
 stockSaving=true
 try{
  while(stockPending){
   const snapshot=stockEpoch
   stockState.textContent='กำลังบันทึก'
   const r=await fetch('/api/item-visibility',{method:'POST',headers:{'Content-Type':'application/json','x-apl-order':'1'},body:JSON.stringify({rev:stockRev,names:[...hiddenStock]}),signal:AbortSignal.timeout(12000)})
   if(!r.ok&&r.status!==409)throw Error()
   const data=await r.json()
   if(!Number.isSafeInteger(data.rev)||!Array.isArray(data.names))throw Error()
   stockRev=data.rev
   if(r.status===409&&snapshot===stockEpoch){
    hiddenStock=new Set(data.names.filter(n=>stockTypes.has(n)))
    stockState.textContent='ใช้ค่าล่าสุดจากเครื่องอื่น'
    showSelection();renderItems()
   }else stockState.textContent='บันทึกแล้ว'
   stockPending=snapshot!==stockEpoch;cacheStock()
  }
 }catch{stockState.textContent='ยังไม่ซิงก์ · รอลองใหม่'}
 finally{stockSaving=false;stockEpoch++}
}
function changeStock(next){
 if(next.size===hiddenStock.size&&[...next].every(n=>hiddenStock.has(n)))return
 hiddenStock=next;stockEpoch++;stockPending=true
 cacheStock();showSelection();renderItems();saveStock()
}
$('stockOpen').onclick=()=>{
 const options=$('stockOptions')
 options.replaceChildren()
 for(const name of stockTypes.keys()){
  const label=document.createElement('label'),input=document.createElement('input')
  input.type='checkbox';input.value=name
  input.onchange=()=>{const next=new Set(hiddenStock);if(input.checked)next.delete(name);else next.add(name);changeStock(next)}
  label.innerHTML=stockArt(name);label.prepend(input);label.append(name);options.append(label)
 }
 showSelection();$('stockDialog').showModal()
}
$('stockAll').onclick=$('stockReset').onclick=()=>changeStock(new Set())
$('stockNone').onclick=()=>changeStock(new Set(stockTypes.keys()))
$('stockDone').onclick=()=>$('stockDialog').close()
showSelection()
