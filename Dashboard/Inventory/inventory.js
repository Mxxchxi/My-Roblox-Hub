const stockTypes=new Map([
 ['Blue Gems',1],['Paid Gems',1],['Beast Egg',2],['Pet Egg',2],['Mythic Token',4],
 ['Guild Loot Bag',2],['World Boss Loot Bag',2],['Arena Ticket',4],['Elemental Key',3],
 ['Crest Token',4],['Ore',3],['Large XP Scroll',5],['Medium XP Scroll',5],['Small XP Scroll',5]
])
const stockName=n=>[...stockTypes.keys()].find(k=>k.toLowerCase()===String(n).trim().toLowerCase())
const stockCache=new Map()
function stockMeta(name){
 const sources=metricAccounts.map(a=>a.loadout?.lt?.diagnostics?.inventory?.[name]).filter(Boolean)
 const images=new Map()
 for(const v of sources)if(/^[1-9]\d{0,19}$/.test(v.icon)){
  const rect=Array.isArray(v.rect)&&v.rect.length===4&&v.rect.every(n=>Number.isSafeInteger(n)&&n>=0)&&v.rect[2]>0&&v.rect[3]>0?v.rect:null
  images.set(JSON.stringify([v.icon,rect]),{icon:v.icon,rect})
 }
 const tiers=[...new Set(sources.map(v=>v.rarity).filter(v=>typeof v==='string'))]
 const key='apl-item-art-v1:'+name
 if(images.size>1)return {}
 if(images.size===1){
  const meta=images.values().next().value
  stockCache.set(name,meta)
  try{localStorage.setItem(key,JSON.stringify(meta))}catch{}
 }
 let cached=stockCache.get(name)
 if(!cached)try{cached=JSON.parse(localStorage.getItem(key))}catch{}
 return {...cached,rarity:tiers.length===1?tiers[0]:''}
}
function stockArt(name){
 const {icon,rect}=stockMeta(name)
 if(!/^[1-9]\d{0,19}$/.test(icon))return '<i class="stockPic" title="ยังไม่มีรูปยืนยันจากเกม">—</i>'
 const crop=Array.isArray(rect)&&rect.length===4&&rect.every(n=>Number.isSafeInteger(n)&&n>=0)&&rect[2]>0&&rect[3]>0
 return '<i class="stockPic"><img alt="" loading="lazy" src="/api/gear-art?id='+icon+(crop?'&sprite=1" data-clip="'+rect.join(','):'')+'"></i>'
}
document.addEventListener('load',e=>{
 const img=e.target
 if(!img.matches?.('.stockPic img[data-clip]'))return
 const [x,y,w,h]=img.dataset.clip.split(',').map(Number)
 if(x+w>img.naturalWidth||y+h>img.naturalHeight){img.parentNode.textContent='—';return}
 const side=Math.max(w,h)
 Object.assign(img.style,{position:'absolute',maxWidth:'none',width:100*img.naturalWidth/side+'%',height:100*img.naturalHeight/side+'%',left:100*((side-w)/2-x)/side+'%',top:100*((side-h)/2-y)/side+'%',visibility:'visible'})
},true)
document.addEventListener('error',e=>{
 if(e.target.matches?.('.stockPic img'))e.target.parentNode.textContent='—'
},true)
function stockQty(n){
 if(n==null)return '—'
 const u=n>=1e9?3:n>=1e6?2:n>=1000?1:0
 return u?String(+(n/1000**u).toFixed(2))+['','K','M','B'][u]:num(n)
}
