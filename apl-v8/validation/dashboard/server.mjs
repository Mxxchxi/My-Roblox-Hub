// Development only. No production URLs or credentials are accepted.
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { project } from './projection.mjs';
const emulator = process.argv.includes('--emulator');
const fixture = new URL('./fixture.json', import.meta.url);
const html = await readFile(new URL('./index.html', import.meta.url));
async function accounts() {
  if (!emulator) return JSON.parse(await readFile(fixture, 'utf8')).accounts;
  const token = process.env.APL_DEV_READER_TOKEN;
  if (!token || !['127.0.0.1:9000','localhost:9000'].includes(process.env.FIREBASE_DATABASE_EMULATOR_HOST))
    throw new Error('Local emulator and development reader token required');
  const url = new URL('http://127.0.0.1:9000/apl/accounts.json');
  url.searchParams.set('ns','demo-apl-v8-default-rtdb');
  url.searchParams.set('auth',token);
  const res = await fetch(url, { signal: AbortSignal.timeout(5000) });
  if (!res.ok) throw new Error('Development store rejected request');
  return await res.json();
}
createServer(async (req,res) => {
  res.setHeader('Cache-Control','no-store');
  res.setHeader('X-Content-Type-Options','nosniff');
  if (req.method !== 'GET') { res.writeHead(405).end(); return; }
  if (req.url === '/') { res.writeHead(200,{'Content-Type':'text/html; charset=utf-8'}).end(html); return; }
  if (req.url !== '/api/dashboard') { res.writeHead(404).end(); return; }
  try {
    const rows=project(await accounts());
    res.writeHead(200,{'Content-Type':'application/json'}).end(JSON.stringify({source:emulator?'local emulator':'synthetic fixture',rows}));
  } catch {
    res.writeHead(503,{'Content-Type':'application/json'}).end(JSON.stringify({error:'Development data unavailable'}));
  }
}).listen(8787,'127.0.0.1',()=>console.log('Development dashboard http://127.0.0.1:8787'));
