// Exercise the checked-out dashboard worker with synthetic Lua payloads.
// Pass a path to Dashboard/worker.mjs. All fetches are intercepted.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { pathToFileURL, fileURLToPath } from 'node:url';
import { resolve } from 'node:path';
const root = resolve(fileURLToPath(new URL('.', import.meta.url)), '..');
const workerPath = process.argv[2];
if (!workerPath) throw new Error('usage: node validation/dashboard-compat.mjs path/to/Dashboard/worker.mjs');
const { default: worker } = await import(pathToFileURL(resolve(workerPath)).href);
const patch = JSON.parse(execFileSync('python3', ['tools/run_lua.py', 'validation/firebase/emit.lua'],
  { cwd: root, encoding: 'utf8' }));
const now = Date.now();
const db = { accounts: {}, history: {} };
for (const [path, value] of Object.entries(patch)) {
  const parts = path.split('/');
  let at = db;
  for (const key of parts.slice(0, -1)) at = at[key] ??= {};
  at[parts.at(-1)] = JSON.parse(JSON.stringify(value).replaceAll('{".sv":"timestamp"}', String(now)));
}
db.accounts.TestPlayer.lt = 'legacy loadout retained';
const history = db.history.TestPlayer;
const env = { FIREBASE_URL: 'https://test-default-rtdb.asia-southeast1.firebasedatabase.app/',
  FIREBASE_WEB_KEY: 'fake_web_key_for_testing_only', APL_READ: 'b'.repeat(64) };
const original = globalThis.fetch;
globalThis.fetch = async url => {
  if (url.startsWith('https://identitytoolkit.googleapis.com/')) return Response.json({ idToken: 'mock-reader' });
  assert.match(url, /^https:\/\/test-default-rtdb\.asia-southeast1\.firebasedatabase\.app\/apl\//);
  if (url.includes('/accounts.json')) return Response.json(db.accounts);
  if (url.includes('/history/TestPlayer.json')) return Response.json(history);
  throw new Error('Unexpected fetch');
};
try {
  const req = new Request('https://vault.example/api/data?name=TestPlayer',
    { headers: { 'oai-authenticated-user-id': 'test-owner' } });
  const res = await worker.fetch(req, env);
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.equal(body.accounts[0].items.Ore.v, 11);
  assert.equal(JSON.parse(body.accounts[0].gear).bag.rows.length, 2);
  assert.ok(body.history.length);
  assert.equal(db.accounts.TestPlayer.lt, 'legacy loadout retained');
  console.log('PASS dashboard worker synthetic payload compatibility');
  console.log('INCONCLUSIVE Main Mode and live drop-rate presentation: worker response does not expose these fields.');
} finally { globalThis.fetch = original; }
