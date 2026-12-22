const stockTypes=new Map([
 ['Blue Gems',1],['Paid Gems',1],['Beast Egg',2],['Pet Egg',2],['Mythic Token',4],
 ['Guild Loot Bag',2],['World Boss Loot Bag',2],['Arena Ticket',4],['Elemental Key',3],
 ['Crest Token',4],['Ore',3],['Large XP Scroll',5],['Medium XP Scroll',5],['Small XP Scroll',5]
])
const stockName=n=>[...stockTypes.keys()].find(k=>k.toLowerCase()===String(n).trim().toLowerCase())
const stockCache=new Map()
function stockMeta(name){
 const sources=cloud.map(a=>a.loadout?.lt?.diagnostics?.inventory?.[name]).filter(Boolean)
 const images=new Map()
 for(const v of sources)if(/^[1-9]\d{0,19}$/.test(v.icon)){
  const rect=Array.isArray(v.rect)&&v.rect.length===4&&v.rect.every(n=>Number.isSafeInteger(n)&&n>=0)&&v.rect[2]>0&&v.rect[3]>0?v.rect:null
  images.set(JSON.stringify([v.icon,rect]),{icon:v.icon,rect})
 }
 const tiers=[...new Set(sources.map(v=>v.rarity).filter(v=>typeof v==='string'))]
 const key='apl-item-art-v1:'+name
 let cached=stockCache.get(name)
 if(!cached)try{cached=JSON.parse(localStorage.getItem(key))}catch{}
 const meta=images.size===1?images.values().next().value:cached
 return {...meta,rarity:tiers.length===1?tiers[0]:''}
}
const failedArt=new Set()
function stockArt(name){
 const {icon,rect}=stockMeta(name)
 const valid=/^[1-9]\d{0,19}$/.test(icon)
 const crop=Array.isArray(rect)&&rect.length===4&&rect.every(n=>Number.isSafeInteger(n)&&n>=0)&&rect[2]>0&&rect[3]>0
 const key=JSON.stringify([name,icon,rect])
 const live=valid&&!failedArt.has(key)
 const source=live?'/api/gear-art?id='+icon+(crop?'&sprite=1':''):originalItems[name]
 return '<i class="stockPic"><img alt="" data-stock="'+name+'" src="'+source+'"'+(live?' data-id="'+icon+'"'+(crop?' data-clip="'+rect.join(',')+'"':''):'')+'></i>'
}
function fallbackStock(img){
 const {stock,id,clip}=img.dataset
 failedArt.add(JSON.stringify([stock,id,clip?clip.split(',').map(Number):null]))
 img.removeAttribute('data-id');img.removeAttribute('data-clip')
 img.src=originalItems[stock]
}
document.addEventListener('load',e=>{
 const img=e.target
 if(!img.matches?.('.stockPic img[data-id]'))return
 const {stock,id,clip}=img.dataset
 const rect=clip?clip.split(',').map(Number):null
 if(rect){
  const [x,y,w,h]=rect
  if(x+w>img.naturalWidth||y+h>img.naturalHeight)return fallbackStock(img)
  const side=Math.max(w,h)
  Object.assign(img.style,{position:'absolute',maxWidth:'none',width:100*img.naturalWidth/side+'%',height:100*img.naturalHeight/side+'%',left:100*((side-w)/2-x)/side+'%',top:100*((side-h)/2-y)/side+'%',visibility:'visible'})
 }
 const meta={icon:id,rect}
 if(JSON.stringify(stockCache.get(stock))!==JSON.stringify(meta)){
  stockCache.set(stock,meta)
  try{localStorage.setItem('apl-item-art-v1:'+stock,JSON.stringify(meta))}catch{}
 }
},true)
document.addEventListener('error',e=>{
 if(e.target.matches?.('.stockPic img[data-id]'))fallbackStock(e.target)
},true)
function stockQty(n){
 if(n==null)return '—'
 const u=n>=1e9?3:n>=1e6?2:n>=1000?1:0
 return u?String(+(n/1000**u).toFixed(2))+['','K','M','B'][u]:num(n)
}
