import {readFileSync} from 'node:fs'
import assert from 'node:assert/strict'
const source=readFileSync(new URL('./sync-age.js',import.meta.url),'utf8')
let now=1800000000000
const cloud=[0,14,15,29,30,81,null].map((m,i)=>({name:'User'+i,seen:m===null?null:new Date(now-m*60000).toISOString()}))
const box={replaceChildren(){this.children=[]}}
const el=(parent,tag,textContent)=>{const node={textContent,style:{}};parent.children.push(node);return node}
const paint=Function('aggregate','idx','cloud','db','$','el','lower','online','Date',source+';paintSyncAge()')
function label(i){
 paint(i===undefined,i,cloud,cloud,()=>box,el,x=>x.toLowerCase(),()=>true,Date)
 return box.children[1]
}
const clock=Date.now
try{
 Date.now=()=>now
 assert.match(label().title,/User5/)
 assert.equal(label().textContent,'Sync ล่าสุด: เมื่อสักครู่')
 for(const [i,color] of ['#60df9a','#60df9a','#ffda69','#ffda69','#ff7d87','#ff7d87','#a1a7b9'].entries())assert.equal(label(i).style.color,color)
 assert.equal(label(6).textContent,'ยังไม่ Sync')
 now+=60000
 assert.equal(label(1).textContent,'Sync ล่าสุด: 15 นาทีที่แล้ว')
 cloud.length=0
 assert.equal(label().textContent,'ยังไม่ Sync')
 console.log('PASS newest, oldest, individual, minute rollover, empty and thresholds')
}finally{Date.now=clock}
