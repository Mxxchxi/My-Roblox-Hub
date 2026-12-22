"""Integrate the sync age indicator into the V38 APL Vault Sites worker."""
import sys,json
from pathlib import Path
p=Path(sys.argv[1])
s=p.read_text()
a=s.index('"<!doctype')
h,n=json.JSONDecoder().raw_decode(s[a:])
start=h.index(" $('stamp').textContent=aggregate?")
end=h.index('\n',start)
h=h[:start]+' paintSyncAge()'+h[end:]
timer="setInterval(()=>document.querySelectorAll('time[data-drop]').forEach(ageLabel),60000)"
assert timer in h and 'function sidebar(users)' in h
h=h.replace(timer,"setInterval(()=>{document.querySelectorAll('time[data-drop]').forEach(ageLabel);paintSyncAge()},60000)")
h=h.replace('function sidebar(users)',Path(__file__).with_name('sync-age.js').read_text()+'\nfunction sidebar(users)')
h=h.replace('</style>',"""#stamp{display:flex;align-items:baseline;white-space:nowrap;min-width:0}
#stamp .syncStatus{overflow:hidden;text-overflow:ellipsis;min-width:0}
#stamp .syncAge{flex:none}
#stamp .syncAge:before{content:' · ';white-space:pre;color:#969db6}
</style>""",1).replace('7.9.64 · V36','7.9.66 · V39')
s=s[:a]+json.dumps(h,ensure_ascii=False)+s[a+n:]
s=s.replace('seen:new Date(x.seen).toISOString()', 'seen:Number.isSafeInteger(x.seen)&&x.seen>0&&x.seen<=8640000000000000?new Date(x.seen).toISOString():null')
p.write_text(s)
