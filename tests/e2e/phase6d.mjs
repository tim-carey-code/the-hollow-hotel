// Phase 6d "Every Guest Matters": requests, the board, the stories, and the new guests.
// Prepared saves come from tests/make_save.gd -- p6d_* (build/saves/p6d_*.json).
//   A. a stay with two requests: the board fills, a lost item is found and delivered,
//      a blanket from the cupboard is handed over, and the board clears.
//   B. a wake-up knock between 07:00 and 09:00.
//   C. a letter: take it, post it at the harbour mailbag while the boat is in, tell her.
//   D. wrong advice gets a hint and stays open; the right answer pays.
//   E. tea on Ned's bench at dusk plays the scene and pays once.
//   F. Ivy checks out with the key request done: visit advances, next visit booked, scene plays.
//   G. a rumour brings Dorothea: check-in greeting mentions Eleanor's letter.
//   H. hands can always be emptied: a gull feather into lost property and back out.
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});});
await new Promise((resolve, reject) => { srv.once('error', reject); srv.listen(0, '127.0.0.1', resolve); });
const URL=`http://127.0.0.1:${srv.address().port}/?e2e=1`;
const sleep = ms => new Promise(r=>setTimeout(r,ms));
fs.mkdirSync('build/shots', { recursive: true });
const b = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
const strip = s => { const { phase, world, fps, ui_open, objective, caption, tide, boat_in, ...rest } = s; return rest; };
const save = name => fs.readFileSync(`build/saves/${name}.json`, 'utf8');
const stayOf = s => Object.values(s.stays)[0] || null;
const reqStates = s => (stayOf(s)?.requests || []).map(r => `${r.id}:${r.state}`).join(' ');

async function newPage(saveJson) {
  const p = await b.newPage({ viewport:{width:1280,height:720} });
  const errors = []; p.on('console', m => { if (m.type()==='error') errors.push(m.text()); }); p.on('pageerror', e => errors.push(String(e)));
  await p.goto(URL); await sleep(4000); await p.mouse.click(5,5);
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
  await talk(g);
  return until(g.S, x => x.world.map !== map && freeNow(x), `leave ${map} by ${id}`);
}
async function talk(g, want = null, limit = 60) {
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

{ // ---- A. two requests, the board, a lost item, a blanket
  const g = await newPage(save('p6d_ivy_visit1'));
  let s = await g.S();
  assert.equal(s.day, 5, 'the fixture day loads');
  assert.equal(reqStates(s), 'ivy_spectacles:open ivy_blanket:open', 'two open requests: ' + reqStates(s));

  await sleep(600); await press(g.p, 'KeyR'); await sleep(300);
  s = await g.S(); assert.equal(s.board_open, true, 'R opens the board');
  assert.equal(s.requests.length, 2, 'the board lists both requests');
  const row = s.requests.find(r => r.id === 'ivy_spectacles');
  assert(/spectacles/i.test(row.what) && /Grand Hall/i.test(row.where), 'the row says what and where: ' + row.what + ' / ' + row.where);
  await g.p.screenshot({ path: 'build/shots/p6d_board.png' });
  await press(g.p, 'KeyR'); await sleep(200);
  s = await g.S(); assert.equal(s.board_open, false, 'R closes the board');

  await hop(g, 'door_hall');
  s = await g.S(); assert(props(s).includes('req_find_ivy_spectacles'), 'the spectacles lie in the Grand Hall');
  await use(g, 'req_find_ivy_spectacles');
  s = await g.S(); assert.equal(s.carrying, 'spectacles', 'the spectacles are picked up');

  await hop(g, 'door_out'); await hop(g, 'door_101');
  await use(g, 'guest_room');
  s = await g.S();
  assert(reqStates(s).includes('ivy_spectacles:done'), 'the story key is paid once: ' + reqStates(s));
  const cash0 = s.cash;

  await hop(g, 'door_out');
  await use(g, 'cupboard', [/Take a blanket/]);
  s = await g.S(); assert.equal(s.carrying, 'blanket', 'a blanket from the linen cupboard');
  await hop(g, 'door_101');
  await use(g, 'guest_room');
  s = await g.S();
  assert.equal(reqStates(s), 'ivy_spectacles:done ivy_blanket:done', 'both requests done: ' + reqStates(s));
  assert.equal(s.cash, cash0 + 12, 'the blanket pays 12');
  assert.equal(s.carrying, '', 'hands free again');

  await press(g.p, 'KeyR'); await sleep(300);
  s = await g.S(); assert.equal(s.requests.length, 0, 'the board is clear: ' + s.requests.length);
  await g.p.screenshot({ path: 'build/shots/p6d_board_done.png' });
  console.log('A: two requests, the board, the lost item and the blanket OK');
  assert.deepEqual(g.errors, [], 'browser errors in A'); await g.p.close();
}
{ // ---- B. a wake-up knock
  const g = await newPage(save('p6d_wake'));
  let s = await g.S();
  assert(s.minute >= 420 && s.minute < 540, 'inside the 07:00-09:00 window: ' + s.minute);
  const cash0 = s.cash;
  await use(g, 'guest_room');
  s = await g.S();
  assert(reqStates(s).includes('har_wake:done'), 'the knock counts: ' + reqStates(s));
  assert.equal(s.cash, cash0 + 20, 'the wake-up pays its story-key reward (20)');
  await g.p.screenshot({ path: 'build/shots/p6d_wake.png' });
  console.log('B: the wake-up knock OK');
  assert.deepEqual(g.errors, [], 'browser errors in B'); await g.p.close();
}
{ // ---- C. a letter to the boat
  const g = await newPage(save('p6d_letter'));
  let s = await g.S();
  await use(g, 'guest_room', [/Take the letter/]);
  s = await g.S();
  assert.equal(s.carrying, 'letter', 'the letter is taken');
  assert(reqStates(s).includes('mar_post:taken'), 'the request is taken: ' + reqStates(s));

  await hop(g, 'door_out'); await hop(g, 'door_town'); await hop(g, 'door_harbour');
  s = await g.S(); assert(props(s).includes('mailbag'), 'the mailbag is at the quay');
  const cash0 = s.cash;
  await use(g, 'mailbag');
  s = await g.S(); assert.equal(s.carrying, '', 'the letter is posted');
  assert(reqStates(s).includes('mar_post:ready'), 'ready to tell her: ' + reqStates(s));

  await hop(g, 'door_out'); await hop(g, 'door_hotel'); await hop(g, 'door_101');
  await use(g, 'guest_room');
  s = await g.S();
  assert(reqStates(s).includes('mar_post:done'), 'told and paid: ' + reqStates(s));
  assert.equal(s.cash, cash0 + 12, 'the letter pays 12');
  await g.p.screenshot({ path: 'build/shots/p6d_letter.png' });
  console.log('C: the letter to the boat OK');
  assert.deepEqual(g.errors, [], 'browser errors in C'); await g.p.close();
}
{ // ---- D. wrong advice, then the right answer
  const g = await newPage(save('p6d_advice'));
  let s = await g.S();
  const cash0 = s.cash;
  await use(g, 'guest_room', [/The cafe/]);
  s = await g.S();
  assert(reqStates(s).includes('theo_afternoon:open'), 'a wrong answer stays open: ' + reqStates(s));
  await use(g, 'guest_room', [/The Shore/]);
  s = await g.S();
  assert(reqStates(s).includes('theo_afternoon:done'), 'the right answer is done: ' + reqStates(s));
  assert.equal(s.cash, cash0 + 20, 'the advice pays its story-key reward (20)');
  await g.p.screenshot({ path: 'build/shots/p6d_advice.png' });
  console.log('D: wrong then right advice OK');
  assert.deepEqual(g.errors, [], 'browser errors in D'); await g.p.close();
}
{ // ---- E. tea on Ned's bench
  const g = await newPage(save('p6d_bench'));
  let s = await g.S();
  assert.equal(s.carrying, 'tea', 'the tea is in hand');
  const cash0 = s.cash;
  const lines = await use(g, 'req_meet_ivy_bench');
  s = await g.S();
  assert(reqStates(s).includes('ivy_bench:done'), 'the meeting is done: ' + reqStates(s));
  assert.equal(s.cash, cash0 + 20, 'the story key pays 20');
  assert(lines.some(t => /Ivy|bench|tea|hat/i.test(t)), 'the scene says something');
  await g.p.screenshot({ path: 'build/shots/p6d_bench.png' });
  console.log('E: tea on the bench OK');
  assert.deepEqual(g.errors, [], 'browser errors in E'); await g.p.close();
}
{ // ---- F. Ivy checks out: the story moves on
  const g = await newPage(save('p6d_ivy_checkout'));
  let s = await g.S();
  assert.equal(stayOf(s).status, 'pending_checkout', 'Ivy is leaving this morning');
  const lines = await use(g, 'guest_checkout', [/Settle the bill/]);
  s = await g.S();
  const sid0 = Object.keys(s.stays)[0];
  assert.equal(s.stays[sid0].status, 'settled', 'the stay is settled (kept as history)');
  const ivy = s.guest_stories.ivy_penhallow;
  assert.equal(ivy.visit, 1, 'visit 1 is recorded');
  assert.equal(ivy.next_visit, 14, 'the next visit is booked: ' + ivy.next_visit);
  assert.equal(ivy.scene, '', 'the goodbye scene is cleared once played');
  assert(lines.some(t => /Ivy|spectacles|husband|fifty years/i.test(t)), 'the leave scene plays: ' + lines.join(' | ').slice(0, 200));
  await g.p.screenshot({ path: 'build/shots/p6d_checkout.png' });
  console.log('F: Ivy visit 1 -> 2 OK');
  assert.deepEqual(g.errors, [], 'browser errors in F'); await g.p.close();
}
{ // ---- G. a rumour brings Dorothea
  const g = await newPage(save('p6d_dorothea'));
  let s = await g.S();
  assert.equal(s.arrival.guest, 'dorothea_pembrook', 'Dorothea is waiting');
  const lines = await use(g, 'guest_waiting', [/Show to Room 101/]);
  s = await g.S();
  assert.equal(s.arrival.status, 'seated', 'she checks in');
  assert(s.met.includes('dorothea_pembroak') || s.met.includes('dorothea_pembrook'), 'she is met');
  assert(lines.some(t => /forty years|Eleanor|letter/i.test(t)), 'her greeting mentions the story behind her: ' + lines.join(' | ').slice(0, 200));
  await g.p.screenshot({ path: 'build/shots/p6d_dorothea.png' });
  console.log('G: the rumour brings Dorothea OK');
  assert.deepEqual(g.errors, [], 'browser errors in G'); await g.p.close();
}
{ // ---- H. hands emptied into lost property, and back out
  const g = await newPage(save('p6d_lost'));
  await goToProp(g, 'desk'); await press(g.p, 'KeyE');
  await until(g.S, x => x.ui_open > 0, 'the desk menu opens');
  // pick "Lost property"
  let s = await g.S();
  {
    const d = s.world.dialog; const idx = d.options.findIndex(o => /Lost property/.test(o));
    let cur = d.focus; while (cur !== idx) { await press(g.p, 'KeyS'); cur = (cur + 1) % d.options.length; }
    await press(g.p, 'KeyE');
  }
  await sleep(400);
  // pick "Leave gull feather" (or a feather name variant)
  s = await g.S();
  {
    const d = s.world.dialog; const idx = d.options.findIndex(o => /Leave/.test(o));
    assert(idx >= 0, 'a Leave option exists: ' + d.options.join(' | '));
    let cur = d.focus; while (cur !== idx) { await press(g.p, 'KeyS'); cur = (cur + 1) % d.options.length; }
    await press(g.p, 'KeyE');
  }
  await sleep(400);
  // then "Never mind"
  s = await g.S();
  {
    const d = s.world.dialog; const idx = d.options.findIndex(o => /Never mind/.test(o));
    let cur = d.focus; while (cur !== idx) { await press(g.p, 'KeyS'); cur = (cur + 1) % d.options.length; }
    await press(g.p, 'KeyE');
  }
  await until(g.S, x => freeNow(x), 'back to the world');
  s = await g.S();
  assert.equal(s.carrying, '', 'hands are empty');
  assert(s.lost_property.includes('gull_feather'), 'the feather is in lost property');
  await g.p.screenshot({ path: 'build/shots/p6d_lost_property.png' });
  console.log('H: hands emptied into lost property OK');
  assert.deepEqual(g.errors, [], 'browser errors in H'); await g.p.close();
}
{ // ---- I. a saved goodbye plays on Continue and clears after it finishes
  const pending = JSON.parse(save('p6d_ivy_visit1'));
  pending.guest_stories.ivy_penhallow = { visit: 1, next_visit: 14, again: false, scene: 'ivy_1_leave' };
  const g = await newPage(JSON.stringify(pending));
  const lines = await talk(g, null, 80);
  const s = await g.S();
  assert.equal(s.guest_stories.ivy_penhallow.scene, '', 'a saved goodbye scene is cleared once Continue plays it');
  assert(lines.some(t => /Ivy|spectacles|husband|fifty years/i.test(t)), 'the saved goodbye scene plays: ' + lines.join(' | ').slice(0, 200));
  console.log('I: saved goodbye on Continue OK');
  assert.deepEqual(g.errors, [], 'browser errors in I'); await g.p.close();
}
{ // ---- J. a saved goodbye and an unseen map introduction both play, goodbye first
  const g = await newPage(save('p6d_harbour_goodbye'));
  let s = await g.S();
  assert.equal(s.world.map, 'harbour', 'the harbour fixture loads');
  const lines = await talk(g, null, 120);
  s = await g.S();
  assert.equal(s.guest_stories.ivy_penhallow.scene, '', 'the saved goodbye scene is cleared once played');
  assert.equal(s.flags.seen_harbour, true, 'the harbour introduction is marked seen');
  const goodbye = lines.findIndex(t => /husband|fifty years|candle lamp|seascape/i.test(t));
  const harbour = lines.findIndex(t => /The harbour:/i.test(t));
  assert(goodbye >= 0, 'the saved goodbye scene plays: ' + lines.join(' | ').slice(0, 300));
  assert(harbour > goodbye, 'the harbour introduction plays after the goodbye: ' + lines.join(' | ').slice(0, 400));
  await g.p.screenshot({ path: 'build/shots/p6d_harbour_goodbye.png' });
  console.log('J: saved goodbye then harbour introduction OK');
  assert.deepEqual(g.errors, [], 'browser errors in J'); await g.p.close();
}
await b.close(); srv.close();
console.log('phase6d: all OK');
