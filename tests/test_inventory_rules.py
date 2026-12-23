"""Offline contract checks. These do not replace Firebase emulator or live tests."""
import json,re,sys
from pathlib import Path
db=json.loads(Path('Dashboard/database.rules.json').read_text())['rules']
a=db['apl']['accounts']['$name']
h=db['apl']['history']['$name']['$slot']
assert db['.read'] is False and db['.write'] is False
assert 'private/sender' in a['.write'] and 'private/sender' in h['.write']
assert a['$other']['.validate'] is False and h['$other']['.validate'] is False
assert a['items']['$item']['$other']['.validate'] is False
def pattern(rule):
    return re.compile(rule.split('matches(/')[1].split('/)')[0])
names=('Blue Gems','Paid Gems','Beast Egg','Pet Egg','Mythic Token','Guild Loot Bag',
       'World Boss Loot Bag','Arena Ticket','Elemental Key','Crest Token','Ore',
       'Large XP Scroll','Medium XP Scroll','Small XP Scroll')
for rule in [a,h]:
    item=pattern(rule['items']['$item']['.validate'])
    for n in names: assert item.fullmatch(n),n
    for n in ('Fake','Ore/seen','Ore ','ore',''): assert not item.fullmatch(n)
for k in ('lt','lg','lp','lb','pm','tv','gd'):
    assert pattern(a['.write']).fullmatch('__'+k+'__12345678901')
assert a['gear']['.validate'].endswith('<= 32000')
assert '== now' in a['seen']['.validate']
for f in sys.argv[1:]:
    for line in Path(f).read_text().splitlines():
        packet=json.loads(line)
        for path,value in packet.items():
            group,name,*fields=path.split('/')
            assert pattern(a['.write']).fullmatch(name)
            stamp={'.sv':'timestamp'}
            def qty(v):
                assert type(v) is int and 0<=v<=9007199254740991
            if group=='history':
                assert pattern(h['.write']).fullmatch(fields[0]) and value['seen']==stamp
                for k,v in value['items'].items():
                    assert item.fullmatch(k)
                    qty(v)
            else:
                assert group=='accounts'
                if fields==['seen']: assert value==stamp
                elif fields and fields[0]=='items':
                    assert item.fullmatch(fields[1]) and value['t']==stamp
                    qty(value['v'])
                else:
                    if fields: assert fields==['gear']
                    else:
                        assert value['seen']==stamp
                        value=value['gear']
                    assert isinstance(value,str) and len(value)<=32000
                    json.loads(value)
print("PASS inventory allowlists, sender constraints, slots and supplied Lua fixture payloads")
