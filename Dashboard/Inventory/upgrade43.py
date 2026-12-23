"""Upgrade the original V42 Worker. No Firebase schema change."""
from pathlib import Path
import json,sys
p=Path(sys.argv[1]);s=p.read_text()
d=Path(__file__).parent
a=s.index('"<!doctype')
h,n=json.JSONDecoder().raw_decode(s[a:])
assert '7.9.69 · V42' in h
icons=json.loads((d/'icons.json').read_text())
assert len(icons)==14
h=h[:h.index('const stockTypes=')]+'const originalItems='+json.dumps(icons)+'\n'+(d/'stock43.js').read_text()+'\n'+(d/'visibility.js').read_text()+h[h.index('function picture(n,c)'):]
h=h.replace('<button id=switchView>', '''<button id=stockOpen>แสดง / ซ่อน</button><dialog id=stockDialog aria-labelledby=stockHeading><div class=row><strong class=push id=stockHeading>ไอเทมที่แสดง</strong><span id=stockCount></span><button id=stockDone aria-label="ปิด">×</button></div><div class=row><button id=stockAll>เลือกทั้งหมด</button><button id=stockNone>ซ่อนทั้งหมด</button><button id=stockReset>คืนค่าเริ่มต้น</button></div><div id=stockOptions></div><small id=stockState role=status></small></dialog><button id=switchView>''')
h=h.replace('</style>','''#stockDialog{box-sizing:border-box;width:min(550px,95vw);max-height:88dvh;overflow:auto;padding:16px;color:#f0f2ff;background:#141725;border:1px solid #424761;border-radius:16px}
#stockDialog::backdrop{background:#030514ad}
#stockDialog button,#stockOpen{font-size:13px;padding:7px 10px}
#stockOptions{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(210px,100%),1fr));gap:5px;margin:12px 0}
#stockOptions label{display:flex;align-items:center;gap:7px;padding:5px 8px;border-radius:8px;background:#ffffff08;cursor:pointer;font-size:13px}
#stockOptions label:hover{background:#ffffff15}
#stockOptions input{width:16px;height:16px;accent-color:#947aff;margin:0}
#stockOptions .stockPic{width:30px;height:30px;margin:0}
#stockCount,#stockState{color:#b9bde1;font-size:12px}

@media(max-width:500px){#stockOptions label{padding:3px 7px}#stockOptions .stockPic{width:26px;height:26px}}
</style>''',1)
h=h.replace('rows.filter(r=>(!cat','rows.filter(r=>!hiddenStock.has(r[0])&&(!cat').replace('orderAtStart=orderEpoch','stockStart=stockEpoch,orderAtStart=orderEpoch').replace('cloud=data.accounts;','acceptStock(data.itemVisibility,stockStart);cloud=data.accounts;')
h=h.replace('if(!stockName(n))continue','if(!stockName(n)||!Number.isSafeInteger(item?.v)||item.v<0)continue')
h=h.replace('7.9.69 · V42','7.9.72 · V45').replace('content="7.9.69"','content="7.9.72"')
s=s[:a]+json.dumps(h,ensure_ascii=False)+s[a+n:]
s=s.replace("'7.9.69'].includes","'7.9.69','7.9.70','7.9.71','7.9.72'].includes")
s=s.replace('function accountOrder(req,env){','function accountOrder(req,env,items=false){').replace("const key='__tq__'+scope","const key='__tq__'+(items?(await mac('visibility|'+scope)).slice(0,20):scope)")
s=s.replace('function orderPost(req,env,url,auth,reply){','function orderPost(req,env,url,auth,reply,items=false){').replace('const {key,read,mac}=await accountOrder(req,env)','const {key,read,mac}=await accountOrder(req,env,items)')
s=s.replace('names.some(n=>typeof n', 'names.some(n=>typeof n').replace('||!/^[a-z0-9_]{1,20}$/.test(n)', '||(items?!'+json.dumps(list(icons))+'.includes(n):!/^[a-z0-9_]{1,20}$/.test(n))')
s=s.replace("if(path==='/api/account-order'&&","if((path==='/api/account-order'||path==='/api/item-visibility')&&").replace('return orderPost(req,env,url,auth,reply)','return orderPost(req,env,url,auth,reply,path==="/api/item-visibility")')
s=s.replace(' return reply(JSON.stringify({accounts,history,maps,accountOrder:preference}', ''' const visibility=await accountOrder(req,env,true)
 let itemVisibility
 try{itemVisibility=await visibility.read(allAccounts[visibility.key])}catch{console.warn('Invalid visibility')}
 return reply(JSON.stringify({accounts,history,maps,itemVisibility,accountOrder:preference}''')
p.write_text(s)
