// Phase 6c "The Crossing": the Harbour, the Shore, the 13:00 boat, luggage, tides, finds, Nell and the Long Night.
// Real keyboard and real clock throughout. Run after: godot --headless --export-release Web build/web-test/index.html
//   A. square -> Harbour -> Shore and back; the boat docks at 13:00; the guest's suitcase rides the trolley at 13:30;
//      carried to the right room after check-in it tips +5 once, never touches affinity, and a reload never pays it again.
//   B. Beachcombing at low tide (tideline and rock pools) and at high tide (no pools); each spot once a day.
//   C. Nell buys a find and sells a fish.
//   D. The satchel survives a reload.
//   E. No boat on the Long Night (day 48 fixture).
//   F. The worst-case night walk from the Shore to the west wing landing, against the 23:00 warning
//      (needs build/saves/full_stage6.json).
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve('build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8096);
const sleep = ms => new Promise(r=>setTimeout(r,ms));
fs.mkdirSync('build/shots', { recursive: true });
const b = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
const strip = s => { const { phase, world, fps, ui_open, objective, caption, tide, boat_in, ...rest } = s; return rest; };

// A v5 state built from the committed v4 morning fixture (day 1 07:00 in the lobby).
function base(mods = {}) {
  const d = JSON.parse(fs.readFileSync('tests/fixtures/save_v4_morning.json', 'utf8'));
  d.version = 5; d.satchel = {}; d.shore = { day: 0, taken: [], bottles_read: [] };
  d.arrival.luggage = ''; d.arrival2.luggage = '';
  d.flags = { ...d.flags, seen_harbour: true, seen_seafront: true, nell_met: true };
  return JSON.stringify(Object.assign(d, mods));
}
async function newPage(saveJson) {
  const p = await b.newPage({ viewport:{width:1280,height:720} });
  const errors = []; p.on('console', m => { if (m.type()==='error') errors.push(m.text()); }); p.on('pageerror', e => errors.push(String(e)));
  await p.goto('http://localhost:8096/?e2e=1'); await sleep(4000); await p.mouse.click(5,5);
  await p.evaluate(s => { window.__hh_cmd = 'load:' + s; }, saveJson);
  await p.waitForFunction(() => window.__hh && window.__hh.world && window.__hh.world.map, null, {timeout:60000});
  await sleep(400);
  return { p, errors, S: () => p.evaluate(() => window.__hh) };
}
async function until(S, cond, label, timeout = 30000) {
  const end = Date.now() + timeout; let s;
  do { s = await S(); if (s && cond(s)) return s; await sleep(30); } while (Date.now() < end);
  throw new Error(`timeout: ${label} (day ${s?.day} min ${s?.minute} map ${s?.world?.map} obj ${s?.objective} dlg ${s?.world?.dialog?.text})`);
}
const press = (p, k, hold = 60) => p.keyboard.press(k, { delay: hold });
async function walkAxis(g, axis, target) {
  const [neg, pos] = axis === 0 ? ['KeyA','KeyD'] : ['KeyW','KeyS'];
  let s = await g.S(); let d = target - s.world.player[axis];
  if (Math.abs(d) > 14) {
    const k = d > 0 ? pos : neg;
    await g.p.keyboard.down(k);
    try { for (let i = 0; i < 600; i++) { s = await g.S(); if ((target - s.world.player[axis]) * (d > 0 ? 1 : -1) <= 12) break; } }
    finally { await g.p.keyboard.up(k); }
    await sleep(60);
  }
  for (let i = 0; i < 80; i++) {
    s = await g.S(); d = target - s.world.player[axis];
    if (Math.abs(d) <= 4) return;
    await press(g.p, d > 0 ? pos : neg, Math.max(16, Math.min(120, Math.abs(d) * 9))); await sleep(50);
  }
  throw new Error(`could not walk axis ${axis} to ${target}`);
}
const freeNow = s => s.world?.map && !s.world.flow && !s.world.dialog && s.ui_open === 0;
async function goToProp(g, id) {
  const s = await until(g.S, x => freeNow(x) && x.world.props.some(q => q.id === id), `free at ${id}`);
  const [x, y] = s.world.props.find(q => q.id === id).stand;
  await walkAxis(g, 1, s.world.lane); await walkAxis(g, 0, x); await walkAxis(g, 1, y);
}
async function hop(g, id) {
  const map = (await g.S()).world.map;
  await goToProp(g, id); await press(g.p, 'KeyE');
  await talk(g);   // a first-visit line may open on arrival
  return until(g.S, x => x.world.map !== map && freeNow(x), `leave ${map} by ${id}`);
}
// Answer dialogue until it ends; `want` picks an option by regex (default the first). Returns the texts seen.
async function talk(g, want = null, limit = 40) {
  const seen = [];
  for (let i = 0; i < limit; i++) {
    await sleep(250); const s = await g.S();
    const d = s.world.dialog;
    if (!d) { if (s.ui_open === 0 && !s.world.flow) return seen; continue; }
    if (seen[seen.length - 1] !== d.text) seen.push(d.text);
    if (d.options && d.options.length > 1) {
      const w = Array.isArray(want) ? want.shift() : want;   // an array answers successive menus, then the last option
      let idx = w ? d.options.findIndex(o => w.test(o)) : (Array.isArray(want) ? d.options.length - 1 : 0); if (idx < 0) idx = d.options.length - 1;
      let cur = d.focus; while (cur !== idx) { await press(g.p, 'KeyS'); cur = (cur + 1) % d.options.length; }
    }
    await press(g.p, 'KeyE');
  }
  throw new Error('dialogue did not end');
}
async function use(g, id, want = null) {
  await goToProp(g, id); await press(g.p, 'KeyE');
  for (let i = 0; i < 60; i++) { const s = await g.S(); if (s.world.dialog || s.ui_open > 0 || s.world.flow) break; await sleep(25); }
  return talk(g, want);
}
const props = s => s.world.props.map(q => q.id);

{ // ---- A. the crossing, the boat and the luggage
  const g = await newPage(base({ day: 2, minute: 772, location: { map: 'town', x: 320, y: 210 }, fired_today: ['shop_open'] }));
  let s = await g.S();
  assert(props(s).includes('door_harbour'), 'the square has a Harbour door');
  assert(!props(s).includes('door_seafront'), 'the old Seafront door is gone');
  await hop(g, 'door_harbour');
  s = await g.S(); assert.equal(s.world.map, 'harbour');
  for (const id of ['board', 'stall', 'trolley', 'mailbag', 'door_shore']) assert(props(s).includes(id), 'harbour has ' + id);
  await hop(g, 'door_shore');
  s = await g.S(); assert.equal(s.world.map, 'seafront');
  for (const id of ['bench', 'tripod', 'lighthouse']) assert(props(s).includes(id), 'shore has ' + id);
  await g.p.screenshot({ path: 'build/shots/p6c_shore.png' });
  await hop(g, 'door_out'); assert.equal((await g.S()).world.map, 'harbour', 'the Shore leads back up to the Harbour');
  s = await until(g.S, x => x.fired_today.includes('boat') && x.world.props.some(q => q.id === 'ferry'), 'the boat docks at 13:00', 40000);
  assert(s.minute >= 780 && s.minute < 810, 'boat docked by 13:00 and the walk was short: ' + s.minute); assert.equal(s.boat_in, true);
  const board = await use(g, 'board');
  assert(board.some(t => /Arrives from the mainland 13:00/.test(t) && /water at/.test(t)), 'the board lists sailings and the tide: ' + board.join(' | '));
  await g.p.screenshot({ path: 'build/shots/p6c_harbour_boat.png' });
  s = await until(g.S, x => x.arrival.luggage === 'quay', 'the suitcase reaches the trolley at 13:30', 60000);
  assert(/suitcase/.test(s.world.props.find(q => q.id === 'trolley').label), 'the trolley shows the suitcase');
  await use(g, 'trolley', /Carry/);
  s = await g.S(); assert.equal(s.carrying, 'luggage'); assert.equal(s.arrival.luggage, 'carrying');
  const cash0 = s.cash;
  await hop(g, 'door_out'); await hop(g, 'door_hotel');
  await use(g, 'guest_waiting', /Room 101/);
  s = await until(g.S, x => x.arrival.status === 'seated', 'Harold checks in');
  assert.equal(s.carrying, 'luggage', 'still carrying the suitcase after check-in');
  const aff0 = JSON.stringify(s.relationships.harold_pike);
  await hop(g, 'door_101');
  s = await until(g.S, x => x.arrival.luggage === 'carried' && freeNow(x), 'the suitcase is delivered', 30000);
  assert.equal(s.cash, cash0 + 5, 'a one-time +5'); assert.equal(s.carrying, '', 'hands free again');
  assert.equal(JSON.stringify(s.relationships.harold_pike), aff0, 'the tip never touches affinity');
  const after = strip(s); await g.p.close();
  const g2 = await newPage(JSON.stringify(after));
  s = await g2.S(); assert.equal(s.cash, cash0 + 5, 'no second tip after a reload'); assert.equal(s.arrival.luggage, 'carried');
  await hop(g2, 'door_out'); await hop(g2, 'door_town'); await hop(g2, 'door_harbour');
  s = await g2.S(); assert(!/suitcase/.test(s.world.props.find(q => q.id === 'trolley').label), 'the trolley is empty after delivery');
  assert.equal(s.cash, cash0 + 5);
  console.log('A: harbour, shore, 13:00 boat and the one-time luggage tip OK');
  assert.deepEqual([...g.errors, ...g2.errors], [], 'browser errors in A'); await g2.p.close();
}
let satchelAfterB = null;
{ // ---- B. beachcombing at low tide, then D. the satchel survives a reload
  // Day 2: high water 07:50 and 19:50, low water 13:50 (window 11:50-15:50).
  const g = await newPage(base({ day: 2, minute: 830, location: { map: 'seafront', x: 60, y: 200 }, fired_today: ['shop_open', 'boat', 'arrivals'] }));
  let s = await g.S();
  assert.equal(s.tide, 'low');
  assert(props(s).includes('rockpool') && props(s).includes('tide_a') && props(s).includes('tide_b'), 'low tide shows the tideline and the rock pools: ' + props(s));
  assert(!props(s).includes('high_water'), 'no high water at low tide');
  await g.p.screenshot({ path: 'build/shots/p6c_low_tide.png' });
  for (const id of ['tide_a', 'tide_b', 'rockpool']) await use(g, id);
  s = await g.S();
  const n = Object.values(s.satchel).reduce((a, c) => a + c, 0);
  assert.equal(n, 3, 'three finds in the satchel: ' + JSON.stringify(s.satchel));
  assert(!props(s).includes('tide_a') && !props(s).includes('tide_b'), 'each tideline spot is taken once a day');
  assert.deepEqual(s.shore.taken.sort(), ['pool', 'tide_a', 'tide_b']);
  satchelAfterB = s.satchel;
  const after = strip(s); await g.p.close();
  const g2 = await newPage(JSON.stringify(after));
  s = await g2.S(); assert.deepEqual(s.satchel, satchelAfterB, 'D: the satchel survives a reload');
  assert(!props(s).includes('tide_a'), 'taken spots stay taken after a reload');
  console.log('B/D: low-tide beachcombing and the satchel across a reload OK', JSON.stringify(s.satchel));
  assert.deepEqual([...g.errors, ...g2.errors], [], 'browser errors in B/D'); await g2.p.close();
}
{ // ---- B2. high tide: no rock pools, the water is up
  const g = await newPage(base({ day: 2, minute: 1000, location: { map: 'seafront', x: 60, y: 200 }, fired_today: ['shop_open', 'boat', 'arrivals'] }));
  let s = await g.S();
  assert.equal(s.tide, 'high');
  assert(!props(s).includes('rockpool'), 'no rock pools at high tide'); assert(props(s).includes('high_water'), 'the water is up');
  assert(props(s).includes('tide_a'), 'the tideline still has a find');
  await g.p.screenshot({ path: 'build/shots/p6c_high_tide.png' });
  await use(g, 'tide_a');
  s = await g.S(); assert.equal(Object.values(s.satchel).reduce((a, c) => a + c, 0), 1, 'one find at high tide');
  console.log('B2: high-tide beachcombing OK', JSON.stringify(s.satchel));
  assert.deepEqual(g.errors, [], 'browser errors in B2'); await g.p.close();
}
{ // ---- C. trade with Nell
  const g = await newPage(base({ day: 2, minute: 840, cash: 50, satchel: { sea_glass: 2 }, location: { map: 'harbour', x: 60, y: 200 }, fired_today: ['shop_open', 'boat', 'arrivals'] }));
  let s = await g.S();
  assert(props(s).includes('nell'), 'Nell is at her stall at 14:00');
  const lines = await use(g, 'nell', [/Sell Sea glass/]);
  s = await g.S();
  assert.equal(s.cash, 54, 'Nell buys sea glass for 4: ' + lines.join(' | ')); assert.deepEqual(s.satchel, { sea_glass: 1 });
  await use(g, 'nell', [/Buy a fish/]);
  s = await g.S(); assert.equal(s.cash, 48, 'a fish costs 6'); assert.equal(s.carrying, 'fish');
  console.log('C: trading with Nell OK');
  assert.deepEqual(g.errors, [], 'browser errors in C'); await g.p.close();
}
{ // ---- E. no boat on the Long Night
  const d = JSON.parse(fs.readFileSync('tests/fixtures/save_v4_long_night.json', 'utf8'));
  d.minute = 775; d.location = { map: 'harbour', x: 60, y: 200 }; d.flags = { ...d.flags, seen_harbour: true };
  const g = await newPage(JSON.stringify(d));
  let s = await g.S(); assert.equal(s.day, 48); assert.equal(s.version, 6, 'the v4 Long Night save migrates to v6');
  await sleep(9000);   // past 13:00 on a real clock
  s = await g.S();
  assert(s.minute > 780, 'the clock passed 13:00: ' + s.minute);
  assert.equal(s.boat_in, false); assert(!props(s).includes('ferry'), 'no ferry at the quay'); assert(!s.fired_today.includes('boat'), 'no boat event');
  const board = await use(g, 'board');
  assert(board.some(t => /NO SAILINGS/.test(t)), 'the board says no sailings: ' + board.join(' | '));
  await g.p.screenshot({ path: 'build/shots/p6c_long_night.png' });
  console.log('E: no boat on the Long Night OK');
  assert.deepEqual(g.errors, [], 'browser errors in E'); await g.p.close();
}
if (fs.existsSync('build/saves/full_stage6.json')) { // ---- F. the worst-case night walk now starts on the Shore
  const d = JSON.parse(fs.readFileSync('build/saves/full_stage6.json', 'utf8'));
  d.minute = 1259; d.fired_today = ['shop_open', 'boat', 'arrivals', 'evening', 'shop_close']; d.arrival = { guest: '', status: 'left', luggage: '' };
  d.location = { map: 'seafront', x: 600, y: 200 }; d.flags = { ...d.flags, seen_harbour: true, seen_seafront: true };
  const g = await newPage(JSON.stringify(d));
  let s = await until(g.S, x => x.hauntings.landing.tonight && freeNow(x), 'the landing stirs at 21:00', 30000);
  await walkAxis(g, 0, 620);   // the far end of the Shore, under the point
  const m0 = (await g.S()).minute, t0 = Date.now();
  for (const door of ['door_out', 'door_out', 'door_hotel', 'door_hall', 'door_courtyard', 'door_west']) await hop(g, door);
  await goToProp(g, 'landing');
  s = await g.S();
  const walkMin = s.minute - m0, walkSec = (Date.now() - t0) / 1000;
  console.log(`F: worst-case night walk, far end of the Shore -> west wing landing: ${walkMin} game minutes, ${walkSec.toFixed(1)} s real`);
  // Recorded in docs/HAUNT_DEADLINE.md: about 89 minutes against the 120 the 23:00 warning leaves. A miss is soft (nothing lost).
  assert(walkMin > 0 && walkMin < 120, 'the longest route fits inside the 120 minutes the 23:00 warning leaves: ' + walkMin);
  assert.deepEqual(g.errors, [], 'browser errors in F'); await g.p.close();
}
await b.close(); srv.close();
console.log('phase6c: all OK');
