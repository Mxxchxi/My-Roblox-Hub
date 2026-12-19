import test from 'node:test';
import assert from 'node:assert/strict';
import worker from './worker.mjs';

const env = {
  FIREBASE_URL: 'https://test-default-rtdb.asia-southeast1.firebasedatabase.app/',
  FIREBASE_WEB_KEY: 'fake_web_key_for_testing_only',
  APL_WRITE: 'a'.repeat(64),
  APL_READ: 'b'.repeat(64)
};
function request(path, method='GET', authenticated=true, pair=false) {
  const headers = {};
  if (authenticated) headers['oai-authenticated-user-id'] = 'test-owner';
  if (pair) headers['x-apl-pair'] = '1';
  return new Request('https://vault.example'+path, {method,headers});
}
test('private routes deny unauthenticated requests', async () => {
  for (const [path,method] of [['/','GET'],['/api/data','GET'],['/api/pair','POST']]) {
    assert.equal((await worker.fetch(request(path,method,false,true),env)).status,403);
  }
});
test('pairing provides only sender credentials and validated configuration', async () => {
  const response = await worker.fetch(request('/api/pair','POST',true,true),env);
  assert.equal(response.status,200);
  assert.match(response.headers.get('cache-control'),/no-store/);
  assert.deepEqual(await response.json(),{v:1,url:env.FIREBASE_URL.slice(0,-1),webKey:env.FIREBASE_WEB_KEY,password:env.APL_WRITE});
});
test('missing or invalid configuration fails closed', async () => {
  for (const config of [{},{...env,FIREBASE_URL:'https://evil.example'},{...env,APL_WRITE:'short'},{...env,FIREBASE_WEB_KEY:'bad'}]) {
    assert.equal((await worker.fetch(request('/api/pair','POST',true,true),config)).status,503);
  }
  assert.equal((await worker.fetch(request('/api/data'),{})).status,503);
  assert.equal((await worker.fetch(request('/api/pair','GET'),env)).status,404);
  assert.equal((await worker.fetch(request('/api/pair','POST'),env)).status,404);
});
test('reader account is separate, history is case-insensitive and ordered',async t=>{
  const now=Date.now();
  const calls=[];
  t.mock.method(globalThis,'fetch',async(url,options)=>{
    calls.push([url,options]);
    if(url.startsWith('https://identitytoolkit.googleapis.com/')) {
      const data=JSON.parse(options.body);
      assert.equal(data.email,'reader@apl.invalid');
      assert.equal(data.password,env.APL_READ);
      return Response.json({idToken:'mock-reader'});
    }
    assert.match(url,/auth=mock-reader/);
    if(url.includes('/accounts.json'))return Response.json({Player:{seen:now,gear:'{}',items:{'Beast Egg':{v:7,t:now},'Pet Egg':{v:12,t:now},'Blue Gems':{v:42,t:now}}}});
    if(url.includes('/history/Player.json'))return Response.json({a:{seen:now-300000,items:{'Blue Gems':30}},b:{seen:now,items:{'Blue Gems':42}},c:{seen:now-8*86400000,items:{'Blue Gems':1}}});
    throw Error('unexpected endpoint');
  });
  const res=await worker.fetch(request('/api/data?name=player'),env);
  assert.equal(res.status,200);
  const body=await res.json();
  assert.equal(body.accounts[0].gear,'{}');assert.equal(body.accounts[0].items['Beast Egg'].v+body.accounts[0].items['Pet Egg'].v,19);
  assert.equal(body.accounts[0].items['Blue Gems'].v,42);
  assert.deepEqual(body.history.map(x=>x.items['Blue Gems']),[42,30]);
  assert.equal(body.history[0].name,'Player');
  assert.equal(calls.length,3);
});
test('dashboard client script parses',async()=>{
  const res=await worker.fetch(request('/'),env);
  assert.equal(res.status,200);
  const html=await res.text();
  assert.doesNotThrow(()=>new Function(html.split('<script>')[1].split('</script>')[0]));
});

test('new gear atlas uses the uploaded game artwork and preserves reference slot order', async()=>{
  const html=await (await worker.fetch(request('/'),env)).text();
  const atlas=html.match(/\.newGearIcon\{[^}]*data:image\/webp;base64,([A-Za-z0-9+/=]+)\)/)?.[1];
  assert.ok(atlas,'embedded reference artwork must exist');
  const bytes=Buffer.from(atlas,'base64');
  assert.equal(bytes.toString('ascii',0,4),'RIFF');
  assert.equal(bytes.toString('ascii',8,12),'WEBP');
  assert.equal(bytes.length,59128);
  const {createHash}=await import('node:crypto');
  assert.equal(createHash('sha256').update(bytes).digest('hex'),'b209dfa027825007bf7ef6e02eeadea7e4a10675c534d2e14a27e3075c2a3504');
  const js=html.split('<script>')[1].split('</script>')[0];
  const artSource=js.slice(js.indexOf('const newGearSlots='),js.indexOf('function allGear('));
  const art=new Function('document',artSource+';return originalArt')({documentElement:{classList:{contains:()=>false}}});
  for(const [slot,cell] of [[0,0],[8,1],[2,2],[17,3],[5,4],[6,5],[7,6],[9,7],[14,8],[15,9],[27,10]]){
    assert.match(art(slot),/class="newGearIcon"/);
    assert.ok(art(slot).includes('data-reference-slot="'+slot+'"'));
    assert.ok(art(slot).includes('background-position:'+cell*10+'% 0%'));
  }
  assert.equal(art(1),'');
  assert.doesNotMatch(art(1),/newGearIcon/);
});
test('new art respects existing manual matching and opt-out without changing live gear stats',async()=>{
  const html=await (await worker.fetch(request('/'),env)).text();
  const js=html.split('<script>')[1].split('</script>')[0];
  const source=js.slice(js.indexOf('function gearName('),js.indexOf('let optionsGear=[]'));
  const storage=new Map([['gear-map-111','3'],['gear-seen-v2-222','5'],['gear-map-333','-1']]);
  const match=new Function('window','localStorage',source+';return matchReference')({},{
    getItem:k=>storage.get(k)??null,setItem:(k,v)=>storage.set(k,String(v))
  });
  const original=[
    {icon:'135171715005845',pct:84,level:7,rank:'A'},
    {icon:'111',pct:79,level:4,rank:'B'},
    {icon:'222',pct:56,level:3,rank:'C'},
    {icon:'333',pct:63,level:2,rank:'B'},
    {icon:'444',pct:40,level:0,rank:'C'}
  ];
  const accounts=[{name:'Player',gear:JSON.stringify({bag:{rows:original}})}];
  assert.equal(match(accounts).length,11);
  const rows=JSON.parse(accounts[0].gear).bag.rows;
  assert.deepEqual(rows.map(r=>r.slot),[8,17,6,undefined,undefined]);
  assert.equal(rows[1].source,'เลือกเอง');
  for(let i=0;i<original.length;i++){
    assert.equal(rows[i].pct,original[i].pct);
    assert.equal(rows[i].level,original[i].level);
    assert.equal(rows[i].rank,original[i].rank);
  }
  assert.equal(rows[3].item,undefined);
  assert.equal(rows[4].item,undefined);
});
test('raid names resolve across accounts without overriding opt-outs or ambiguous IDs',async()=>{
  const html=await (await worker.fetch(request('/'),env)).text();
  const source=html.slice(html.indexOf('function gearName('),html.indexOf('let optionsGear=[]'));
  const match=new Function('window','localStorage',source+';return matchReference')({},{getItem:k=>k==='gear-map-3'?'-1':null});
  const account=rows=>({name:'Test',gear:JSON.stringify({bag:{rows}})});
  const accounts=[account([{item:'ARSENAL HORROR’S MAW'},{icon:'2',item:'Glacier Leash'},{icon:'3',item:'Frostfire Bow'},{icon:'4',item:'Arsenal Horror Heart'},{icon:'4',item:'Arsenal Horror Rifle'}]),account([{icon:'2'},{icon:'4'}])];
  match(accounts);
  const [a,b]=accounts.map(x=>JSON.parse(x.gear).bag.rows);
  assert.deepEqual(a.map(r=>r.slot),[0,27,undefined,7,5]);
  assert.equal(a[2].noReference,true);
  assert.equal(a[4].rarity,'Mythic');
  assert.deepEqual(b.map(r=>r.slot),[27,undefined]);
});
test('legacy names, decorated names and Roblox asset URLs resolve to current artwork',async()=>{
  const html=await (await worker.fetch(request('/'),env)).text();
  const source=html.slice(html.indexOf('function gearName('),html.indexOf('let optionsGear=[]'));
  const match=new Function('window','localStorage',source+';return matchReference')({},{getItem:()=>null});
  const rows=[{item:'ปืนกระดูกสีแดง'},{item:'[Secret] Glacier Leash +5',icon:'rbxassetid://123'},{icon:'123:0:0'},{item:'Arsenal Horror Maw'}];
  const accounts=[{name:'Player',gear:JSON.stringify({bag:{rows}})}];
  match(accounts);
  assert.deepEqual(JSON.parse(accounts[0].gear).bag.rows.map(r=>r.slot),[5,27,27,0]);
});
