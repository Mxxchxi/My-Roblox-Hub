"""V47 to V48. Only confirmed BAG item writes count toward inventory time."""
import sys,json
from pathlib import Path
p=Path(sys.argv[1])
s=p.read_text()
assert '7.9.74 · V47' in s
s=s.replace("'7.9.74'].includes","'7.9.74','7.9.75'].includes")
a=s.index('"<!doctype')
h,n=json.JSONDecoder().raw_decode(s[a:])
h=h.replace('7.9.74 · V47','7.9.75 · V48').replace('content="7.9.74"','content="7.9.75"')
assert 'const pending=metricAccounts.some' in h
h=h.replace('const pending=metricAccounts.some',"""const bagTime=a=>Math.max(0,...Object.entries(a.items||{}).filter(([name,v])=>stockName(name)&&!['Blue Gems','Paid Gems'].includes(stockName(name))&&Number.isSafeInteger(v?.t)&&Number.isSafeInteger(v?.v)).map(([,v])=>Math.floor(v.t/1000)))
 const pending=metricAccounts.some""")
h=h.replace("+' · Sync เกียร์ '+fmt(a.gearSync)", "+' · Sync เกียร์ '+fmt(a.gearSync)+' · บันทึกรายการ BAG ล่าสุด '+fmt(bagTime(a))")
h=h.replace("node.title=metricAccounts.map(a=>{","""if(metricAccounts.length===1)node.textContent+=' · Sync เกียร์ '+fmt(metricAccounts[0].gearSync)+' · BAG ล่าสุด '+fmt(bagTime(metricAccounts[0]))
 node.title=metricAccounts.map(a=>{""")
assert 'BAG ล่าสุด' in h
p.write_text(s[:a]+json.dumps(h,ensure_ascii=False)+s[a+n:])
