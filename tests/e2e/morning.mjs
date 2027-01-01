// Playtest 2026-12-31 follow-up: lighthouse return spawn, Market Day in the square, morning tables and patrons.
// Run after: godot --headless --export-release Web build/web/index.html
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{
  const u = decodeURIComponent(q.url.split('?')[0]);
  if (u.split('/').some(part => part === '..')) { r.writeHead(404); r.end(); return; }
  const f = path.normalize(path.join(root, u === '/' ? 'index.html' : u));
  if (f !== root && !f.startsWith(root + path.sep)) { r.writeHead(404); r.end(); return; }
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});
});
const port = await new Promise((res, rej) => { srv.once('error', rej); srv.listen(0, '127.0.0.1', () => res(srv.address().port)); });
const sleep = ms => new Promise(r=>setTimeout(r,ms));
fs.mkdirSync('build/shots', { recursive: true });
const b = await chromium.launch({ executablePath:'/usr/bin/chromium' });

function base(mods = {}) {
  const d = JSON.parse(fs.readFileSync('tests/fixtures/save_v5_morning.json', 'utf8'));
  d.flags = { ...d.flags, seen_harbour: true, seen_seafront: true, nell_met: true };
  return JSON.stringify(Object.assign(d, mods));
}
async function newPage(saveJson) {
  const p = await b.newPage({ viewport:{width:1280,height:720} });
  const errors = []; p.on('console', m => { if (m.type()==='error') errors.push(m.text()); }); p.on('pageerror', e => errors.push(String(e)));
  await p.goto(`http://127.0.0.1:${port}/?e2e=1`); await sleep(4000); await p.mouse.click(5,5);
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
  await walkAxis(g, 1, s.world.lane); await walkAxis(g, 0, x);
  try { await walkAxis(g, 1, y); }
  catch (e) {   // a patron sits behind a solid table: walk round its side
    await walkAxis(g, 0, x - 40); await walkAxis(g, 1, y); await walkAxis(g, 0, x);
  }
}
async function talk(g, want = null, limit = 40) {
  const seen = [];
  for (let i = 0; i < limit; i++) {
    await sleep(250); const s = await g.S();
    const d = s.world.dialog;
    if (!d) { if (s.ui_open === 0 && !s.world.flow) return seen; continue; }
    if (seen[seen.length - 1] !== d.text) seen.push(d.text);
    if (d.options && d.options.length > 1) {
      const w = Array.isArray(want) ? want.shift() : want;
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

{ // ---- A. leaving the lighthouse puts you back at the lighthouse door on the shore
  const g = await newPage(base({ day: 2, minute: 900, memory_stage: 'resolved',
    location: { map: 'seafront', x: 520, y: 200 }, fired_today: ['shop_open', 'boat', 'arrivals'] }));
  await goToProp(g, 'lighthouse'); await press(g.p, 'KeyE');
  await until(g.S, x => x.world.map === 'lighthouse' && freeNow(x), 'inside the lighthouse');
  await goToProp(g, 'door_out'); await press(g.p, 'KeyE');
  const s = await until(g.S, x => x.world.map === 'seafront' && freeNow(x), 'back on the shore');
  const [px, py] = s.world.player;
  assert(Math.abs(px - 532) <= 8 && Math.abs(py - 150) <= 10, `exits at the lighthouse door (532,150), at ${px.toFixed(0)},${py.toFixed(0)}`);
  assert(Math.abs(px - 42) > 100, 'not at the harbour door on the far left');
  assert.deepEqual(g.errors, [], 'browser errors in A'); await g.p.close();
  console.log('A: lighthouse exit spawns at the lighthouse door');
}

{ // ---- B. Market Day: stalls and vendors 09:00-close, gossip, the deal and the hotel's stall
  const g = await newPage(base({ day: 5, minute: 600, location: { map: 'town', x: 320, y: 260 }, fired_today: ['shop_open'] }));
  let s = await g.S(); let ids = props(s);
  for (const id of ['market_stall_deal', 'market_stall', 'market_stall_hotel', 'market_vendor_a', 'market_vendor_b', 'town_table_a', 'town_table_b', 'mira_todd']) {
    assert(ids.includes(id), 'market morning has ' + id + ': ' + ids.join(','));
  }
  await g.p.screenshot({ path: 'build/shots/playtest_market.png' });
  const said = await use(g, 'market_vendor_a');
  assert(said.join(' ').includes('best bargains'), 'the vendor tells the day\'s market gossip: ' + said.join(' | '));
  const deal = await use(g, 'market_stall_deal', [/Not today/]);
  assert(deal.join(' ').includes("Today's deal"), 'the deal stall offers today\'s deal: ' + deal.join(' | '));
  const cash0 = (await g.S()).cash;
  await goToProp(g, 'market_stall_hotel'); await press(g.p, 'KeyE');
  s = await until(g.S, x => x.flags.market_stall_day === 5, 'manning the hotel stall');
  assert.equal(s.cash, cash0 + 20, 'the hotel stall pays +20 once');
  await g.p.close(); assert.deepEqual(g.errors, [], 'browser errors in B');
  console.log('B: Market Day stalls, gossip, deal and the hotel stall');
}

{ // ---- C. Morning town and cafe: tables, seated patrons and the villagers
  const town = await newPage(base({ day: 6, minute: 600, location: { map: 'town', x: 320, y: 260 }, fired_today: ['shop_open'] }));
  let s = await town.S(); let ids = props(s);
  assert(!ids.some(id => id.startsWith('market_')), 'no stalls on an ordinary day');
  for (const id of ['town_table_a', 'town_table_b', 'mira_todd', 'patron_patron_farmer']) assert(ids.includes(id), 'ordinary morning has ' + id + ': ' + ids.join(','));
  await town.p.screenshot({ path: 'build/shots/playtest_town_morning.png' });
  const far = await use(town, 'patron_patron_farmer');
  assert(far.join(' ').length > 10, 'the seated patron says a line: ' + far.join(' | '));
  await town.p.close(); assert.deepEqual(town.errors, [], 'browser errors in C (town)');

  const cafe = await newPage(base({ day: 5, minute: 600, location: { map: 'cafe', x: 320, y: 250 }, fired_today: ['shop_open'] }));
  s = await cafe.S(); ids = props(s);
  for (const id of ['cafe_table_a', 'cafe_table_b', 'cafe_table_c']) assert(ids.includes(id), 'cafe has ' + id);
  const patrons = ids.filter(id => id.startsWith('patron_'));
  assert(patrons.length >= 1 && patrons.length <= 3, 'the cafe seats 1-3 patrons: ' + patrons.join(','));
  await cafe.p.screenshot({ path: 'build/shots/playtest_cafe_morning.png' });
  const bark = await use(cafe, patrons[0]);
  assert(bark.join(' ').length > 10, 'the cafe patron says a line: ' + bark.join(' | '));
  await cafe.p.close(); assert.deepEqual(cafe.errors, [], 'browser errors in C (cafe)');
  console.log('C: morning tables, patrons and villagers');
}

{ // ---- D. Before the market opens the square is ordinary
  const g = await newPage(base({ day: 5, minute: 480, location: { map: 'town', x: 320, y: 260 } }));
  const ids = props(await g.S());
  assert(!ids.some(id => id.startsWith('market_')), 'no stalls at 08:00');
  assert(ids.includes('mira_todd'), 'Mira is already sweeping at 08:00');
  await g.p.close(); assert.deepEqual(g.errors, [], 'browser errors in D');
  console.log('D: before 09:00 the square has no stalls');
}

await b.close(); srv.close();
console.log('morning: all OK');
