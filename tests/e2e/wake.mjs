// Wake-up calls and the morning checkout (playtest 2026-12-31): Theo's checkout morning —
// 07:00 lobby (no "(leaving)" actor), knock in the room, settle at the desk; and the missed-knock path
// (no knock by 09:00 → the short missed toast, lobby actor, the full missed line in the room, settle).
// Run after: godot --headless --export-release "Web Test" build/web-test/index.html
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=decodeURIComponent(q.url.split('?')[0]);
  if (u.split('/').some(p=>p==='..')) { r.writeHead(404); r.end(); return; }
  const f=path.normalize(path.join(root, u==='/'?'index.html':u));
  if (f!==root && !f.startsWith(root+path.sep)) { r.writeHead(404); r.end(); return; }
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});});
const port = await new Promise((res,rej)=>{ srv.once('error',rej); srv.listen(0,'127.0.0.1',()=>res(srv.address().port)); });
const sleep = ms => new Promise(r=>setTimeout(r,ms));
fs.mkdirSync('build/shots', { recursive: true });
const b = await chromium.launch({ executablePath:'/usr/bin/chromium' });
function base(mods = {}) {
  const d = JSON.parse(fs.readFileSync('tests/fixtures/save_v5_checkout_due.json', 'utf8'));
  d.day = 2; d.minute = 420; d.fired_today = []; d.last_settled_day = 1;
  d.stays = { stay_1: { guest: 'theo_lark', room: 'room_101', checkin_day: 1, checkout_day: 2, matched: true,
    requests: [{ id: 'theo_wake', state: 'open' }], paid: false, status: 'pending_checkout' } };
  d.rooms.room_101.condition = 'occupied'; d.rooms.room_101.stay_id = 'stay_1';
  d.arrival = { guest: '', status: 'none' }; d.arrival2 = { guest: '', status: 'none' };
  return JSON.stringify(Object.assign(d, mods));
}

async function newPage() {
  const p = await b.newPage({ viewport:{width:1280,height:720} });
  const errors = []; p.on('console', m => { if (m.type()==='error') errors.push(m.text()); }); p.on('pageerror', e => errors.push(String(e)));
  await p.goto(`http://127.0.0.1:${port}/?e2e=1`); await sleep(4000); await p.mouse.click(5,5);
  await p.evaluate(s => { window.__hh_cmd = 'load:' + s; }, base());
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
const ids = s => s.world.props.map(q => q.id);
const wakeState = s => s.stays?.stay_1?.requests?.[0]?.state;

{ // ---- 1. knock first: no "(leaving)" at 07:00, knock in the room, then settle at the desk
  const g = await newPage();
  let s = await g.S();
  assert.equal(s.minute, 420, '07:00'); assert.equal(s.world.map, 'lobby');
  assert(!ids(s).includes('guest_checkout'), 'no leaving actor in the lobby at 07:00');
  assert(s.objective.includes('Knock at'), 'objective asks for the knock: ' + s.objective);
  assert.equal(wakeState(s), 'open', 'wake is open');
  await g.p.screenshot({ path:'build/shots/theo_01_lobby_0700.png' });
  const cash0 = s.cash;
  await goToProp(g, 'door_101'); await press(g.p, 'KeyE');
  await until(g.S, x => x.world.map === 'room_101' && freeNow(x), 'in room 101');
  s = await g.S();
  assert(ids(s).includes('guest_room'), 'Theo is in the room'); assert(!ids(s).includes('hettie'), 'no Hettie');
  await g.p.screenshot({ path:'build/shots/theo_02_room_before_knock.png' });
  const said = await use(g, 'guest_room');
  assert(said.join(' ').includes('I\'m dressed'), 'the knock answers: ' + said.join(' | '));
  assert.equal(wakeState(await g.S()), 'done', 'wake done after the knock');
  const cashKnocked = (await g.S()).cash;
  assert(cashKnocked > cash0, 'the knock pays its request reward: ' + (cashKnocked - cash0));
  await goToProp(g, 'door_out'); await press(g.p, 'KeyE');
  s = await until(g.S, x => x.world.map === 'lobby' && freeNow(x), 'back in lobby');
  assert(ids(s).includes('guest_checkout'), 'Theo (leaving) is in the lobby after the knock');
  await g.p.screenshot({ path:'build/shots/theo_03_lobby_after_knock.png' });
  const bill = await use(g, 'guest_checkout', [/Settle/]);
  s = await g.S();
  assert(bill.join(' ').includes('Bill settled'), 'bill paid: ' + bill.join(' | '));
  assert.equal(s.stays.stay_1.status, 'settled', 'stay settled'); assert.equal(s.cash, cashKnocked + 65, 'bill nets +65 after the knock');
  assert.equal(s.rooms.room_101.condition, 'dirty', 'room needs cleaning');
  assert.deepEqual(g.errors, [], 'browser errors in 1'); await g.p.close();
  console.log('1: knock first -> settle (+65); the lobby actor waited for the knock');
}

{ // ---- 2. missed knock: jump past 09:00, Theo appears with the missed line and can still be settled
  const g = await newPage();
  const before = (await g.S()).phase;
  for (let i = 0; i < 20; i++) { await press(g.p, 'Tab'); await sleep(200); const s = await g.S(); if (s.phase !== before) break; await sleep(150); }
  const s1 = await until(g.S, x => freeNow(x) && x.minute >= 540, 'past 09:00', 20000);
  assert.equal(wakeState(s1), 'missed', 'wake is missed after 09:00');
  assert(ids(s1).includes('guest_checkout'), 'Theo (leaving) appears in the lobby after 09:00');
  const toast = s1.world.toast || '';
  assert(toast.includes('Theo Lark') && toast.includes("I'd have slept through the end of the world"), 'the missed toast carries the first line: ' + toast);
  assert(toast.length <= 100, 'the missed toast fits the HUD one-line toast (' + toast.length + ' chars)');
  await g.p.screenshot({ path:'build/shots/theo_04_lobby_missed.png' });
  await goToProp(g, 'door_101'); await press(g.p, 'KeyE');
  await until(g.S, x => x.world.map === 'room_101' && freeNow(x), 'in room 101 (missed)');
  await goToProp(g, 'guest_room'); await press(g.p, 'KeyE');
  await sleep(600);
  const d = (await g.S()).world.dialog;
  const text = d ? d.text : '';
  assert(text.includes('holding the boat'), 'the guest speaks the missed line: ' + text);
  await g.p.screenshot({ path:'build/shots/theo_05_room_missed_line.png' });
  await talk(g);
  await goToProp(g, 'door_out'); await press(g.p, 'KeyE');
  await until(g.S, x => x.world.map === 'lobby' && freeNow(x), 'lobby after missed room visit');
  const bill = await use(g, 'guest_checkout', [/Settle/]);
  const s2 = await g.S();
  assert(bill.join(' ').includes('Bill settled'), 'settles after the miss: ' + bill.join(' | '));
  assert.equal(s2.stays.stay_1.status, 'settled', 'stay settled after miss');
  assert.deepEqual(g.errors, [], 'browser errors in 2'); await g.p.close();
  console.log('2: missed knock -> short toast, lobby actor at 09:00, full missed line in the room, settles');
}

await b.close(); srv.close();
console.log('wake: all OK');
