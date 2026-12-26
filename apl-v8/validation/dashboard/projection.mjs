// Read-only development projection. Input is an /apl snapshot from an authorized test store.
const WINDOW = 18000;
const accountName = s => typeof s === 'string' && /^[A-Za-z0-9_]{1,20}$/.test(s);
const integer = n => Number.isSafeInteger(n) && n >= 0;
const sidecar = /^__(pm|gd|v8g|lt|lg|lp|lb)__([0-9]+)$/;
function parse(raw) {
  if (typeof raw !== 'string' || raw.length > 32000) return null;
  try { const v = JSON.parse(raw); return v && typeof v === 'object' ? v : null; } catch { return null; }
}
export function modeSelection(raw, name) {
  if (!raw || raw.account !== name || !['Raid','Story','Infinity','OFF'].includes(raw.mode)
      || raw.auto !== (raw.mode !== 'OFF')) return null;
  if (raw.mode === 'Raid' && (!['Arsenal Horror','Siege Golem','Twin Devils'].includes(raw.boss)
      || !['KEEP','NORMAL','NIGHTMARE','ABYSS'].includes(raw.difficulty))) return null;
  if (raw.mode === 'Story' && (!Number.isInteger(raw.world) || ![1,2].includes(raw.world)
      || typeof raw.stage !== 'string' || (raw.stage !== '' && !/^\d+-\d+$/.test(raw.stage)))) return null;
  return { mode: raw.mode, boss: raw.boss, difficulty: raw.difficulty, stage: raw.stage,
    world: raw.world, label: raw.mode === 'Raid' ? 'Raid · '+raw.boss :
      raw.mode === 'Story' && raw.stage ? 'Story · '+raw.stage : raw.mode };
}
function validCounts(counts) {
  if (!counts || typeof counts !== 'object' || Array.isArray(counts)) {
    return Array.isArray(counts) && counts.length === 0;
  }
  let total = 0;
  for (const [k,v] of Object.entries(counts)) {
    if (!/^(g\d+(?::\d+:\d+)?|n:.{1,120})$/.test(k) || !integer(v) || v === 0) return false;
    total += v;
  }
  return total <= 500;
}
const unavailable = reason => ({ status: 'unavailable', reason, observedIncreasePerHour: null, confirmedDropRate: null });
function finish(status, count, span, end, reason) {
  return { status, observedIncrease: count, observedSpanSeconds: span, end,
    observedIncreasePerHour: status === 'full' && span > 0 ? count * 3600 / span : null,
    confirmedDropRate: null, reason };
}
export function snapshotRate(h, name, id, now) {
  if (!h || h.schema !== 1 || h.account !== name || h.userId !== id || h.gap !== 1800
      || !Array.isArray(h.samples) || !h.samples.length || h.samples.length > 32) return unavailable('Invalid snapshot history');
  let prev = -1;
  for (const s of h.samples) {
    if (!s || !integer(s.at) || s.at <= prev || !validCounts(s.counts)) return unavailable('Invalid sample');
    prev = s.at;
  }
  if (h.at !== prev || h.at > now) return unavailable('Invalid sample time');
  const end = h.at, start = end - WINDOW;
  if (now - end > h.gap) return finish('stale', 0, 0, end, 'Latest scan is stale');
  const samples = h.samples;
  let baseline = -1;
  for (let i=0; i<samples.length; i++) if (samples[i].at <= start) baseline = i;
  let full = baseline >= 0 && start - samples[baseline].at <= h.gap;
  let first = full ? baseline : Math.max(0, baseline + 1);
  let count = 0, boundaryUncertain = false;
  for (let i=first+1; i<samples.length; i++) {
    const a=samples[i-1], b=samples[i];
    if (b.at-a.at > h.gap) full=false;
    let gain=0, lost=0;
    for (const [k,v] of Object.entries(b.counts)) gain += Math.max(0, v-(a.counts[k] || 0));
    for (const [k,v] of Object.entries(a.counts)) lost += Math.max(0, v-(b.counts[k] || 0));
    // A replacement can be a sale, trade or upgrade. Match the conservative V7 ledger.
    if (lost > 0) gain=0;
    if (a.at < start && b.at > start && gain > 0) { boundaryUncertain=true; full=false; continue; }
    count += gain;
  }
  const span = full ? WINDOW : Math.max(0, end-samples[first].at);
  return finish(full ? 'full' : 'partial', count, span, end,
    boundaryUncertain ? 'Change crosses the window boundary' : full ? 'Observed net increases; source of gains unverified' : 'Less than five hours of continuous samples');
}
export function legacyRate(h, name, now) {
  if (!h || h.account !== name || !integer(h.at) || !integer(h.since) || !integer(h.gap)
      || h.gap < 1 || h.gap > 3600 || !Array.isArray(h.events) || h.at > now || h.since > h.at)
    return unavailable('Invalid legacy ledger');
  if (now-h.at > h.gap) return finish('stale', 0, 0, h.at, 'Latest scan is stale');
  const start=h.at-WINDOW, ids=new Set();
  let count=0, full=h.since<=start;
  for (const e of h.events) {
    if (!Array.isArray(e) || typeof e[0] !== 'string' || !/^g\d+$/.test(e[0])
        || !integer(e[1]) || !Number.isSafeInteger(e[2]) || !integer(e[3]) || e[3]>e[1]
        || e[1]>h.at || typeof e[4] !== 'string' || ids.has(e[4])) return unavailable('Invalid or duplicate event');
    ids.add(e[4]);
    if (e[2]>0 && e[1]>start) {
      if (e[3]<start) full=false;
      else count+=e[2];
    }
  }
  return finish(full ? 'full' : 'partial', count, Math.min(WINDOW,h.at-h.since), h.at,
    'Legacy observed increases; source of gains unverified');
}
export function project(accounts, nowMs=Date.now()) {
  const rows = new Map(), modes = new Map(), histories = new Map();
  for (const [key,record] of Object.entries(accounts || {})) {
    if (!record || !integer(record.seen)) continue;
    const match=sidecar.exec(key);
    if (!match) {
      if (accountName(key)) rows.set(key,{name:key,seen:record.seen,items:record.items || {},gear:record.gear});
      continue;
    }
    const raw=parse(record.gear);
    if (!raw || !accountName(raw.account)) continue;
    const [_,kind,id]=match;
    const target=kind==='pm' ? modes : (kind==='gd' || kind==='v8g') ? histories : null;
    if (!target || (kind==='v8g' && raw.userId!==id)) continue;
    const prev=target.get(raw.account);
    if (!prev || record.seen>prev.seen) target.set(raw.account,{raw,seen:record.seen,kind,id});
    else if (record.seen===prev.seen && id!==prev.id) target.set(raw.account,{seen:record.seen,raw:null,kind,id});
  }
  return [...rows.values()].map(row=>{
    const m=modes.get(row.name), h=histories.get(row.name);
    const selection=modeSelection(m?.raw,row.name);
    const rate=!h?.raw ? unavailable('No verified gear history') : h.kind==='v8g'
      ? snapshotRate(h.raw,row.name,h.id,Math.floor(nowMs/1000))
      : legacyRate(h.raw,row.name,Math.floor(nowMs/1000));
    return {...row,mainMode:selection,modeSeen:m?.seen ?? null,rate};
  });
}
// The existing worker returns ISO seen values and an accounts array.
// This adapter is development-only and does not modify the deployed worker.
export function projectWorkerResponse(response, nowMs=Date.now()) {
  const accounts={};
  for (const row of Array.isArray(response?.accounts) ? response.accounts : []) {
    if (!row || !accountName(row.name) || typeof row.seen!=='string') continue;
    const seen=Date.parse(row.seen);
    if (!integer(seen)) continue;
    accounts[row.name]={seen,items:row.items,gear:row.gear};
  }
  return {...response,accounts:project(accounts,nowMs)};
}
