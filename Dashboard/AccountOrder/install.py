"""Apply the account sorting module to the original V35 Sites worker."""
import json
from pathlib import Path
import sys
root=Path(__file__).resolve().parent
p=Path(sys.argv[1])
s=p.read_text()
a=s.index('"<!doctype')
h,n=json.JSONDecoder().raw_decode(s[a:])
assert '7.9.64 · V35' in h and 'function sidebar(users)' in h
h=h.replace('7.9.64 · V35','7.9.64 · V36').replace('<small id=userCount></small>','''<small id=userCount></small><small id=sidebarSaveState role=status></small><button id=resetAccounts title="คืนลำดับตามชื่อ" aria-label="คืนลำดับตามชื่อ">↺</button>''')
h=h.replace('</style>','''#resetAccounts{padding:0 4px;background:none;border:0;color:#baadff;font:18px/18px Arial}
.sideHeading{position:relative}
#sidebarSaveState:not(:empty){position:absolute;top:100%;right:2px;background:#282541;color:#eeeaff;padding:4px 8px;border-radius:5px;z-index:5;pointer-events:none}
.accountGrip{display:grid;place-items:center;flex:0 0 19px;order:-1;margin:0 -4px;height:22px;touch-action:none;user-select:none;cursor:grab;font:16px/1 Arial;color:#948eb1}
.accountGrip:hover,.accountGrip:active{color:#e4dcff;cursor:grabbing}
#live .person{transition:opacity .12s,background-color .12s}
#live .moving{opacity:.48;background:#413267}
#live .insertTop{box-shadow:inset 0 3px #af90ff}
#live .insertBottom{box-shadow:inset 0 -3px #af90ff}
@media(prefers-reduced-motion:reduce){#live .person{transition:none}}
</style>''',1)
h=h.replace('function sidebar(users){',(root/'account-order.js').read_text()+'''function sidebar(users){
 latestUsers=users
 if(dragAccount)return
 resetAccounts.disabled=!orderKey||users.length<2
 users=accountRows(users)''').replace('   const info=mainLabel(x)','   bindGrip(b,lower(name))\n   const info=mainLabel(x)').replace('let requestId=++seq,revision=mapRevision','let requestId=++seq,orderAtStart=orderEpoch,revision=mapRevision').replace('cloud=data.accounts;','acceptOrder(data.accountOrder,orderAtStart);cloud=data.accounts;')
s=s[:a]+json.dumps(h,ensure_ascii=False)+s[a+n:]
s=s.replace('export default {async fetch(req,env){',(root/'server.js').read_text()+'\nexport default {async fetch(req,env){')
s=s.replace(' function splitMaps(all){',""" if(path==='/api/account-order'&&req.method==='POST'){
  if(!validURL||!validKey||!validSecret(env.APL_READ)||!validSecret(env.APL_WRITE))return reply('',undefined,503)
  return orderPost(req,env,url,auth,reply)
 }
 function splitMaps(all){""").replace(' return reply(JSON.stringify({accounts,history,maps})',""" const order=await accountOrder(req,env)
 let preference
 try{preference=await order.read(allAccounts[order.key])}catch{console.warn('Invalid account order')}
 return reply(JSON.stringify({accounts,history,maps,accountOrder:preference})""")
end="""</script></html>",'text/html')"""
assert end in s
s=s.replace(end,"""</script></html>".replace('<meta charset=utf-8>', '<meta charset=utf-8><meta name="apl-order" content="'+(env.APL_READ?(await accountOrder(req,env)).scope:'')+'">'),'text/html')""")
p.write_text(s)
