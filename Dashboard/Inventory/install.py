"""Apply the inventory UI to the APL Vault V39 Worker."""
import json,sys
from pathlib import Path
p=Path(sys.argv[1])
s=p.read_text()
a=s.index('"<!doctype')
h,n=json.JSONDecoder().raw_decode(s[a:])
assert '7.9.66 · V39' in h
h=h.replace('7.9.66 · V39','7.9.69 · V42').replace('content="7.9.64"','content="7.9.69"')
h=h.replace("['ทั้งหมด','เพชร','อาหาร','วัตถุดิบ','อื่น ๆ']","['ทั้งหมด','เพชร','ไข่และถุง','วัตถุดิบ','ตั๋วและโทเคน','EXP']")
h=h.replace('function picture(n,c){',Path(__file__).with_name('inventory.js').read_text()+'''
function picture(n,c){
 if(stockTypes.has(n))return stockArt(n)''')
h=h.replace('</style>', '''.stockPic{display:inline-grid;place-items:center;position:relative;overflow:hidden;width:36px;height:36px;vertical-align:middle;margin-right:6px;color:#939bbb}
.stockPic img{width:100%;height:100%;object-fit:contain;image-rendering:pixelated}
.stockPic img[data-clip]{visibility:hidden}
.mini>.stockPic{grid-row:1/3;width:46px;height:46px;margin:0}
.symbol .stockPic{width:100%;height:100%;margin:0}
#tiles .mini b{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
</style>''',1)
h=h.replace("qty.textContent='×'+num(v)","qty.textContent=v==null?'—':'×'+stockQty(v);qty.title=v==null?'ยังไม่มีจำนวนที่ยืนยันได้':num(v)")
h=h.replace('const tile=compactTile(r[0],r[1],r[2],cats[r[1]])','''const meta=stockMeta(r[0])
 const tile=compactTile(r[0],r[1],r[2],meta.rarity||cats[r[1]])''')
h=h.replace("if(aggregate)tile.title=r[0];","if(aggregate||r[2]==null)tile.title=r[0]+(r[2]==null?' · ยังไม่มีข้อมูล':' · '+r[4]+'/'+metricAccounts.length+' บัญชีมีข้อมูล');")
i=h.index(' for(const {a} of selected)for(const r of a.rows){')
j=h.index(' const getGem=',i)
h=h[:i]+''' for(const {a} of selected)for(const r of a.rows){
  const name=stockName(r[0])
  if(!name||!Number.isSafeInteger(r[2])||r[2]<0)continue
  const key=lower(name)
  if(!merged.has(key))merged.set(key,[name,stockTypes.get(name),0,r[3],0])
  const entry=merged.get(key)
  entry[2]+=r[2];entry[4]++
 }
 const rows=[...stockTypes].map(([name,type])=>merged.get(lower(name))||[name,type,null,null,0])
'''+h[j:]
h=h.replace('const eggs=rows.filter(r=>/ egg$/i.test(r[0]))','const eggs=rows.filter(r=>r[2]!=null&&/ egg$/i.test(r[0]))').replace("getGem('blue gems'),icon(0)","getGem('blue gems'),stockArt('Blue Gems')").replace("getGem('paid gems'),icon(1)","getGem('paid gems'),stockArt('Paid Gems')")
h=h.replace('Object.entries(y.items).map','Object.entries(y.items).filter(([n])=>stockName(n)).map').replace('changes.filter(y=>lower(y.name)===lower(db[idx].name))','changes.filter(y=>lower(y.name)===lower(db[idx].name)&&Object.keys(y.items).some(stockName))')
h=h.replace("qty.textContent=num(r[2]);itemGrowth", "qty.textContent=stockQty(r[2]);qty.title=r[2]==null?'ยังไม่มีข้อมูล':num(r[2]);itemGrowth").replace('if(!aggregate&&!r[3])el(action','if(!aggregate&&r[2]!=null&&!r[3])el(action')
h=h.replace('sort((x,y)=>[y[2]-x[2]','sort((x,y)=>Number(x[2]==null)-Number(y[2]==null)||[y[2]-x[2]')
h=h.replace("if(n==='Pity')continue","if(!stockName(n))continue").replace("put(n,n.endsWith(' Gems')?1:n.endsWith(' Egg')?4:2,item.v,true)","put(stockName(n),stockTypes.get(stockName(n)),item.v,true)")
h=h.replace("Player | TAIYAKI | 200","Player | Ore | 200").replace("if(Number.isSafeInteger(v))found.push([m[1],m[2],v])","if(Number.isSafeInteger(v)&&stockName(m[2]))found.push([m[1],stockName(m[2]),v])")
h=h.replace("function put(n,c,v,remote=false){","function put(n,c,v,remote=false){n=stockName(n);c=stockTypes.get(n);")
h=h.replace("visible=lines.filter(({item:r})=>","visible=lines.filter(({item:r})=>r.kind!=='Item'||stockName(r.name)).filter(({item:r})=>")
h=h.replace('<input id=item required maxlength=65>หมวดหมู่<select id=category>',"""<select id=item required>'+[...stockTypes.keys()].map(n=>'<option>'+n+'</option>').join('')+'</select>หมวดหมู่<select id=category disabled>""")
h=h.replace("$('item').readOnly=!!r;$('category').selectedIndex=(r?.[1]||2)-1;", """$('item').disabled=!!r;$('item').onchange=()=>{$('category').selectedIndex=(stockTypes.get($('item').value)||0)-1};$('item').onchange();""")
s=s[:a]+json.dumps(h,ensure_ascii=False)+s[a+n:]
s=s.replace("'7.9.66'].includes","'7.9.66','7.9.67','7.9.68','7.9.69'].includes")
p.write_text(s)
