// Local REST validation only. No production URL or credentials are accepted.
import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { resolve } from 'node:path';
import { createMockUserToken } from '@firebase/util';

const here = fileURLToPath(new URL('.', import.meta.url));
const root = resolve(here, '../..');
const host = process.env.FIREBASE_DATABASE_EMULATOR_HOST;
if (!['127.0.0.1:9000', 'localhost:9000'].includes(host ?? '')) {
  throw new Error('Run with the local database emulator using the documented demo project.');
}
const project = 'demo-apl-v8';
const payload = JSON.parse(execFileSync('python3', ['tools/run_lua.py', 'validation/firebase/emit.lua'],
  { cwd: root, encoding: 'utf8' }));
const token = uid => createMockUserToken({ sub: uid }, project);
async function request(method, path, body, uid) {
  const url = new URL(`http://127.0.0.1:9000/${path}.json`);
  url.searchParams.set('ns', project + '-default-rtdb');
  if (uid && uid !== 'owner') url.searchParams.set('auth', token(uid));
  const res = await fetch(url, { method, headers: { 'content-type': 'application/json', ...(uid === 'owner' ? { authorization: 'Bearer owner' } : {}) },
    body: body === undefined ? undefined : JSON.stringify(body), signal: AbortSignal.timeout(10000) });
  const text = await res.text();
  return { status: res.status, value: text ? JSON.parse(text) : null };
}
const send = body => request('PATCH', 'apl', body, 'sender-test');
const read = path => request('GET', path, undefined, 'reader-test');
beforeEach(async () => {
  assert.equal((await request('PUT', '', null, 'owner')).status, 200);
  assert.equal((await request('PUT', 'private', { sender: 'sender-test', reader: 'reader-test' }, 'owner')).status, 200);
});
test('Lua combined payload is accepted and readable with server timestamps', async () => {
  assert.equal((await send(payload)).status, 200);
  const { status, value } = await read('apl');
  assert.equal(status, 200);
  assert.equal(value.accounts.TestPlayer.items.Ore.v, 11);
  assert.ok(Math.abs(Date.now() - value.accounts.TestPlayer.seen) < 30000);
  assert.equal(JSON.parse(value.accounts.TestPlayer.gear).bag.count, 2);
  assert.equal(JSON.parse(value.accounts.TestPlayer.gear).bag.rows[0].level, 5);
  assert.ok(value.history.TestPlayer);
});
test('unauthenticated and reader writes are denied', async () => {
  assert.equal((await request('PATCH', 'apl', payload)).status, 401);
  assert.equal((await request('PATCH', 'apl', payload, 'reader-test')).status, 401);
});
test('invalid field rejects the entire combined patch', async () => {
  const bad = { ...payload, 'accounts/TestPlayer/items/Ore': { v: -1, t: { '.sv': 'timestamp' } } };
  assert.equal((await send(bad)).status, 401);
  assert.equal((await read('apl/accounts/TestPlayer')).value, null);
});
test('replacement removes old gear rows and retains unrelated legacy fields', async () => {
  assert.equal((await request('PUT', 'apl/accounts/TestPlayer', { seen: 1, lt: 'legacy' }, 'owner')).status, 200);
  assert.equal((await send(payload)).status, 200);
  const next = { ...payload, 'accounts/TestPlayer/gear': JSON.stringify({ at: 1700000900,
    bag: { count: 1, rows: [{ item: 'Test Gear', uid: 'two', level: 2 }] } }) };
  assert.equal((await send(next)).status, 200);
  const { value } = await read('apl/accounts/TestPlayer');
  assert.equal(JSON.parse(value.gear).bag.rows.length, 1);
  assert.equal(value.lt, 'legacy');
});
test('unknown fields and oversized gear are rejected', async () => {
  assert.equal((await send({ ...payload, 'accounts/TestPlayer/unknown': true })).status, 401);
  assert.equal((await send({ ...payload, 'accounts/TestPlayer/gear': 'x'.repeat(32001) })).status, 401);
});
test('separate account paths do not overwrite each other', async () => {
  assert.equal((await send(payload)).status, 200);
  const other = Object.fromEntries(Object.entries(payload).map(([k,v]) => [k.replaceAll('TestPlayer','OtherPlayer'),v]));
  assert.equal((await send(other)).status, 200);
  const { value } = await read('apl/accounts');
  assert.ok(value.TestPlayer && value.OtherPlayer);
});
test('three consecutive combined snapshots replace current gear and update quantities', async () => {
  for (let i = 0; i < 3; i++) {
    const next = { ...payload, 'accounts/TestPlayer/items/Ore': { v: i + 1, t: { '.sv': 'timestamp' } },
      'accounts/TestPlayer/gear': JSON.stringify({ at: 1700000000 + i * 900,
        bag: { count: 1, rows: [{ item: 'Test Gear', uid: 'two', level: i + 1 }] } }) };
    assert.equal((await send(next)).status, 200);
    const { value } = await read('apl/accounts/TestPlayer');
    assert.equal(value.items.Ore.v, i + 1);
    assert.equal(JSON.parse(value.gear).bag.rows[0].level, i + 1);
  }
});
// Phase 6.1 cases use the real Lua serializers and local demo namespace only.
test('mode and five-hour snapshot sidecars preserve legacy account fields', async () => {
  const p=JSON.parse(execFileSync('python3',['tools/run_lua.py','validation/firebase/emit_phase61.lua'],
    {cwd:root,encoding:'utf8'}));
  assert.equal((await send(payload)).status,200);
  assert.equal((await send({...p.mode,...p.gear})).status,200);
  const {value}=await read('apl/accounts');
  const {project}=await import('../dashboard/projection.mjs');
  const rows=project(value,Date.now()), row=rows.find(r=>r.name==='TestPlayer');
  assert.equal(rows.length,1);
  assert.equal(row.mainMode.label,'Raid · Twin Devils');
  assert.equal(row.rate.status,'full');
  assert.equal(row.rate.observedIncreasePerHour,4);
  assert.equal(value.TestPlayer.items.Ore.v,11);
  assert.ok(Math.abs(Date.now()-value.__v8g__123.seen)<30000);
});
test('phase 6.1 sidecars remain protected by sender authorization',async()=>{
  const p=JSON.parse(execFileSync('python3',['tools/run_lua.py','validation/firebase/emit_phase61.lua'],
    {cwd:root,encoding:'utf8'}));
  assert.equal((await request('PATCH','apl',{...p.mode,...p.gear},'reader-test')).status,401);
  assert.equal((await request('PATCH','apl',{...p.mode,...p.gear})).status,401);
});
