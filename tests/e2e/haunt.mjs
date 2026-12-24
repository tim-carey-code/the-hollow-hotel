// Fast repro of the Room 103 mirror beat: loads a prepared night-2 save and runs it N times.
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve('build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8095);
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const save = fs.readFileSync('build/saves/night2.json','utf8');
const b = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
const runs = Number(process.argv[2] || 3);
for (let n=0;n<runs;n++){
  const p = await b.newPage({ viewport:{width:1280,height:720} });
  const logs=[]; p.on('console',m=>logs.push(m.type()+': '+m.text())); p.on('pageerror',e=>logs.push('PAGEERROR '+e));
  await p.goto('http://localhost:8095/?e2e=1'); await sleep(4000); await p.mouse.click(5,5);
  await p.evaluate(s=>{ window.__hh_cmd = 'load:'+s; }, save);
  await p.waitForFunction(()=>window.__hh && window.__hh.world && window.__hh.world.map==='room_103' && window.__hh.phase===3, null, {timeout:60000});
  await sleep(500);
  const S = () => p.evaluate(()=>window.__hh);
  await p.keyboard.press('KeyE');                        // at the mirror
  for (let i=0;i<12;i++){
    await sleep(400); const s = await S();
    if (s.world.map==='memory_103') break;
    const d = s.world.dialog;
    if (d) { console.log(`run ${n} step ${i}: "${d.text.slice(0,40)}" opts=${d.options.length} focus=${d.focus} ui_open=${s.ui_open}`);
             if (d.options.length>1) { const idx = d.options.findIndex(o=>/Turn around/.test(o)); for (let k=0;k<idx;k++) await p.keyboard.press('KeyS'); }
             await p.keyboard.press('KeyE'); }
  }
  const s = await S(); console.log(`run ${n}: map=${s.world.map} memory=${s.memory_stage} ui_open=${s.ui_open}`);
  assert.equal(s.world.map, 'memory_103', 'the mirror opens the memory');
  assert.equal(s.memory_stage, 'active');
  // Eleanor's mirror reflection must not leak into the memory: exactly one Eleanor, now and after it settles.
  const eleanors = x => x.world.spirits.filter(o => o.tex === 'char_eleanor').length;
  assert.equal(eleanors(s), 1, 'one Eleanor on arrival in memory_103 (no leaked reflection)');
  await sleep(400);
  assert.equal(eleanors(await S()), 1, 'one Eleanor 400 ms after arrival (no leaked reflection)');
  await sleep(1900);
  // a spirit does not replay its fade-in on rebuilds: once settled it stays fully visible
  assert((await S()).world.spirits.every(o => o.reveal === 1), 'spirits fully revealed after the fade-in');
  await sleep(0);
  assert.equal((await S()).minute, s.minute, 'the clock stops throughout the memory set piece');
  if (logs.some(l=>/error/i.test(l))) console.log(logs.filter(l=>/error/i.test(l)).slice(0,5).join('\n'));
  await p.screenshot({path:`build/shots/haunt_${n}.png`});
  await p.close();
}

// ---------------------------------------------------------------------------------------------
// Phase 6a follow-up: the soft 01:00 deadline (docs/HAUNT_DEADLINE.md). Real clock, real UI.
//   A. 23:00 warning: caption, toast, amber clock and the night objective, while Eleanor is pending.
//   B. A reload after 23:00 never refires it.
//   C. A miss through the 01:00 doze: morning toast, nothing lost, "Tonight from 21:00", then a catch-up
//      the next night through the real doors to the mirror.
//   D. Measurements for docs/HAUNT_DEADLINE.md section 4 (skipped without build/saves/full_stage6.json).
// ---------------------------------------------------------------------------------------------
const seed = (mods = {}) => { const d = JSON.parse(save); Object.assign(d, mods); return JSON.stringify(d); };
const GONE = { guest: '', status: 'left' };   // the 22:00 guest has gone home, so only the haunting leads the objective
const NIGHT_FIRED = ['shop_open','arrivals','evening','shop_close','night','guest_leaves'];
const strip = s => { const { phase, world, fps, ui_open, objective, caption, ...rest } = s; return rest; };
async function newPage(saveJson, ready = s => s.world && s.world.map) {
  const p = await b.newPage({ viewport:{width:1280,height:720} });
  const errors = []; p.on('console', m => { if (m.type()==='error') errors.push(m.text()); }); p.on('pageerror', e => errors.push(String(e)));
  await p.goto('http://localhost:8095/?e2e=1'); await sleep(4000); await p.mouse.click(5,5);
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
  // Hold the key down the way a player does, polling the position, and stop short; then tap to the mark.
  // No long tap-and-correct, so game minutes measure the route.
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
  return until(g.S, x => x.world.map !== map && freeNow(x), `leave ${map} by ${id}`);
}
// Answer dialogue until it ends; `want` is a regex for the option to pick, otherwise the first option.
async function talk(g, want = null, limit = 60) {
  for (let i = 0; i < limit; i++) {
    await sleep(250); const s = await g.S();
    const d = s.world.dialog;
    if (!d || !d.options) { if (s.ui_open === 0) return s; continue; }
    let idx = want ? d.options.findIndex(o => want.test(o)) : 0; if (idx < 0) idx = 0;
    let cur = d.focus; while (cur !== idx) { await press(g.p, 'KeyS'); cur = (cur + 1) % d.options.length; }
    await press(g.p, 'KeyE');
  }
  throw new Error('dialogue did not end');
}

{ // ---- A. the 23:00 warning, from a real clock
  const g = await newPage(seed({ minute: 1379, arrival: GONE, fired_today: NIGHT_FIRED }));
  let s = await g.S();
  assert.equal(s.day, 2); assert.equal(s.haunt_tonight, true);
  assert.equal(s.fired_today.includes('late'), false, 'the warning has not fired yet');
  assert(/Room 103/.test(s.objective) && /before 01:00/.test(s.objective), 'night objective names the place and the deadline: ' + s.objective);
  assert.equal(s.world.clock_late, false, 'gold clock before 23:00');
  let sawCaption = '', sawToast = '', sawAmber = false;
  const end = Date.now() + 20000;
  while (Date.now() < end) {
    s = await g.S();
    if (/strikes eleven/.test(s.caption)) sawCaption = s.caption;
    if (/night is getting on/.test(s.world.toast)) sawToast = s.world.toast;
    if (s.world.clock_late) sawAmber = true;
    if (s.fired_today.includes('late') && sawCaption && sawToast && sawAmber) break;
    await sleep(25);
  }
  assert(s.fired_today.includes('late'), "'late' is recorded in fired_today"); assert(sawCaption, 'caption at 23:00'); assert(sawToast, 'toast at 23:00'); assert(sawAmber, 'HUD clock turns amber');
  assert(/Room 103/.test(sawToast), 'the toast names the haunting: ' + sawToast);
  assert(s.minute >= 1380 && s.minute < 1390, 'it fired at 23:00, not later: ' + s.minute);
  await g.p.screenshot({ path: 'build/shots/haunt_late.png' });
  console.log('A: 23:00 warning OK:', sawToast);
  assert.deepEqual(g.errors, [], 'browser errors in A'); await g.p.close();
}
{ // ---- B. reload after 23:00: no second warning, and the amber stays while pending
  const g0 = await newPage(seed({ minute: 1379, arrival: GONE, fired_today: NIGHT_FIRED }));
  await until(g0.S, s => s.fired_today.includes('late'), 'warning fired');
  const after = strip(await g0.S()); await g0.p.close();
  const g = await newPage(JSON.stringify({ ...after, minute: 1395 }));
  const s0 = await g.S(); assert.equal(s0.world.toast, '', 'a fresh page shows no toast'); 
  assert.equal(s0.world.clock_late, true, 'still amber after a reload while pending');
  for (let i = 0; i < 60; i++) { const s = await g.S(); assert.equal(s.caption, '', 'no caption after reload'); assert(!/getting on/.test(s.world.toast), 'no toast after reload'); await sleep(50); }
  assert.deepEqual((await g.S()).fired_today.filter(e => e === 'late').length, 1, "'late' recorded once");
  console.log('B: no refire after reload OK');
  assert.deepEqual(g.errors, [], 'browser errors in B'); await g.p.close();
}
{ // ---- C. a miss through the 01:00 doze, then catch up the next night
  const g = await newPage(seed({ minute: 1493, arrival: GONE, fired_today: [...NIGHT_FIRED, 'late'] }));
  const before = await g.S();
  assert.equal(before.world.clock_late, true);
  let s = await until(g.S, x => x.day === 3 && x.world.map === 'owner', 'the doze wakes the player in the owner quarters', 40000);
  s = await until(g.S, x => /mirror/i.test(x.world.toast) && /Eleanor will return/i.test(x.world.toast), 'morning toast names the missed haunting', 30000);
  assert.equal(s.cash, before.cash, 'a miss costs nothing'); assert.deepEqual(s.clues, before.clues, 'no clue lost');
  assert.equal(s.flags.photo_placed, true, 'the photograph stays'); assert.equal(s.memory_stage, 'none');
  assert.equal(s.world.clock_late, false, 'gold clock in the morning');
  assert(/Tonight from 21:00: Room 103/.test(s.objective), 'daytime objective after a miss: ' + s.objective);
  await g.p.screenshot({ path: 'build/shots/haunt_miss_morning.png' });
  console.log('C1: miss toast and daytime objective OK:', s.world.toast, '|', s.objective);
  // Tab to night (test-only phase advance), answering whatever dialogue the night opens with.
  for (let i = 0; i < 40 && (await g.S()).phase !== 3; i++) { await press(g.p, 'Tab'); await sleep(300); const x = await g.S(); if (x.world.dialog) await talk(g); }
  s = await until(g.S, x => x.phase === 3 && freeNow(x), 'night again');
  assert.equal(s.haunt_tonight, true, 'Eleanor returns at the next 21:00');
  console.log('C2: objective at night:', s.objective);
  assert(/before 01:00/.test(s.objective) || /guest/i.test(s.objective), 'the night objective carries the deadline (a waiting guest line can lead): ' + s.objective);
  // Through the real doors: owner -> lobby -> Room 103 -> mirror.
  await hop(g, 'door_out'); await goToProp(g, 'door_103'); await press(g.p, 'KeyE');
  await talk(g, /./, 8).catch(() => {});
  await until(g.S, x => x.world.map === 'room_103' && freeNow(x), 'inside Room 103', 30000);
  await goToProp(g, 'mirror'); await press(g.p, 'KeyE');
  await until(g.S, x => !!x.world.dialog, 'the mirror speaks after half a second of quiet', 10000);
  await talk(g, /Turn around/, 12).catch(() => {});
  s = await until(g.S, x => x.world.map === 'memory_103', 'the mirror still opens the memory', 30000);
  assert.equal(s.memory_stage, 'active'); await sleep(1500);
  assert.equal((await g.S()).minute, s.minute, 'the clock is stopped in the memory');
  console.log('C3: catch-up the next night OK (mirror opens memory_103)');
  assert.deepEqual(g.errors, [], 'browser errors in C'); await g.p.close();
}
if (fs.existsSync('build/saves/full_stage6.json')) { // ---- D. measurements: the real worst-case night walk and the longest haunting
  const base = JSON.parse(fs.readFileSync('build/saves/full_stage6.json', 'utf8'));
  base.minute = 1259; base.fired_today = ['shop_open','arrivals','evening','shop_close']; base.arrival = { guest: '', status: 'left' };
  base.location = { map: 'owner', x: 292.5, y: 187 };
  const g = await newPage(JSON.stringify(base));
  let s = await until(g.S, x => x.hauntings.landing.tonight && freeNow(x), 'the landing stirs at 21:00', 30000);
  await goToProp(g, 'rest_chair');                       // start from the owner's armchair, as after a rest
  const m0 = (await g.S()).minute, t0 = Date.now();
  for (const door of ['door_out', 'door_hall', 'door_courtyard', 'door_west']) await hop(g, door);
  await goToProp(g, 'landing');
  s = await g.S();
  const walkMin = s.minute - m0, walkSec = (Date.now() - t0) / 1000;
  console.log(`D1 worst-case walk, owner's armchair -> west wing landing: ${walkMin} game minutes, ${walkSec.toFixed(1)} s real`);
  assert(walkMin > 0 && walkMin < 120, 'the longest route fits inside the 120 minutes the 23:00 warning leaves: ' + walkMin);
  const m1 = s.minute, t1 = Date.now();
  await press(g.p, 'KeyE');
  let frozen = true, last = m1;
  for (let i = 0; i < 400; i++) {
    await sleep(250); const x = await g.S();
    if (x.world.dialog?.options) {
      if (x.minute !== m1) frozen = false;
      let idx = 0; let cur = x.world.dialog.focus; while (cur !== idx) { await press(g.p, 'KeyS'); cur = (cur + 1) % x.world.dialog.options.length; }
      await press(g.p, 'KeyE');
    } else if (x.world.dialog || x.world.flow) { if (x.minute !== m1) frozen = false; }
    else if (x.world.map === 'west' && x.hauntings.landing.stage === 'active' && x.ui_open === 0 && !x.world.flow && Math.abs(x.world.player[0] - 330) > 18) {   // the guided walk (walk_gate)
      await walkAxis(g, 0, 326).catch(() => {});   // the gate takes over once the player is close enough
    }
    last = x.minute;
    if (process.env.DEBUG_D) console.log(i, x.world.map, x.world.player.map(Math.round), x.world.flow, x.ui_open, x.world.dialog?.text?.slice(0,50), x.hauntings.landing.stage, x.minute);
    if (x.hauntings.landing.stage === 'resolved') break;
  }
  s = await g.S();
  const haunt_sec = (Date.now() - t1) / 1000;
  console.log(`D2 longest haunting (landing): ${haunt_sec.toFixed(1)} s real, ${s.minute - m1} game minutes spent, stage ${s.hauntings.landing.stage}`);
  assert.equal(s.hauntings.landing.stage, 'resolved', 'the landing resolves through the real UI');
  assert(s.minute - m1 <= 3, 'a haunting set piece spends (almost) no game time: ' + (s.minute - m1));
  assert.deepEqual(g.errors, [], 'browser errors in D'); await g.p.close();
}
await b.close(); srv.close();
