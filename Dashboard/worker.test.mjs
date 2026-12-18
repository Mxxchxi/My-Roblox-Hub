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

