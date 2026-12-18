import { randomBytes } from 'node:crypto';
import { writeFile, access } from 'node:fs/promises';
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getDatabase } from 'firebase-admin/database';

const projectId = process.env.FIREBASE_PROJECT_ID;
const url = (process.env.FIREBASE_URL || '').replace(/\/$/, '');
const webKey = process.env.FIREBASE_WEB_KEY;
const output = new URL('./.env.local', import.meta.url);
if (!/^[a-z][a-z0-9-]{4,29}$/.test(projectId || '') ||
    !/^https:\/\/[a-z0-9-]+(?:\.firebaseio\.com|\.[a-z0-9-]+\.firebasedatabase\.app)$/.test(url) ||
    !/^[A-Za-z0-9_-]{20,128}$/.test(webKey || '')) {
  console.error('Provide valid FIREBASE_PROJECT_ID, FIREBASE_URL and FIREBASE_WEB_KEY locally.');
  process.exit(1);
}
async function run() {
  try { await access(output); throw Error('Output already exists; refusing to overwrite.'); }
  catch (err) { if (err.code !== 'ENOENT') throw err; }
  const app = initializeApp({credential:applicationDefault(),projectId,databaseURL:url});
  const auth = getAuth(app);
  const db = getDatabase(app);
  const roles = ['sender','reader'];
  const binding = (await db.ref('private').get()).val();
  if (binding !== null) throw Error('Private bindings already exist; inspect manually.');
  for (const role of roles) {
    try { await auth.getUserByEmail(role+'@apl.invalid'); throw Error('Dedicated Auth user already exists.'); }
    catch (err) { if (err.code !== 'auth/user-not-found') throw err; }
  }
  const passwords = Object.fromEntries(roles.map(role=>[role,randomBytes(32).toString('hex')]));
  const env = 'FIREBASE_URL='+url+'\nFIREBASE_WEB_KEY='+webKey+'\nAPL_WRITE='+passwords.sender+'\nAPL_READ='+passwords.reader+'\n';
  await writeFile(output,env,{flag:'wx',mode:0o600});
  const uids = {};
  for (const role of roles) {
    const user = await auth.createUser({email:role+'@apl.invalid',password:passwords[role]});
    uids[role]=user.uid;
  }
  await db.ref('private').set(uids);
  console.log('Created dedicated Auth users and UID bindings. Local .env.local is ready; do not share it.');
}
try { await run(); }
catch { console.error('Provisioning stopped. Inspect local .env.local and Firebase console before retrying; no existing credentials will be overwritten.'); process.exit(1); }
