// Phase 6e "The lighthouse and the last rooms": three memory mysteries.
// Prepared saves come from tests/make_save.gd -- p6e_* (build/saves/p6e_*.json).
//   A. keeper: count the lit windows, retreat mid-memory, come back and answer.
//   B. dog: wrong advice, retreat mid-memory, return and show the lead.
//   C. conjuror: wrong order, retreat, return and set silk, lantern, dove-cage.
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
const save = name => fs.readFileSync(`build/saves/${name}.json`, 'utf8');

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
async function enterBy(g, id, map) {
  const before = (await g.S()).world.map;
  await goToProp(g, id); await press(g.p, 'KeyE');
  await talk(g);
  await until(g.S, x => x.world.map === map && freeNow(x), `${before} -> ${map} by ${id}`, 30000);
}
async function leaveBy(g, id, map) {
  const before = (await g.S()).world.map;
  await goToProp(g, id); await press(g.p, 'KeyE');
  await talk(g);
  await until(g.S, x => x.world.map === map && freeNow(x), `${before} -> ${map} by ${id}`, 30000);
}

{ // ---- A. keeper
  const g = await newPage(save('p6e_keeper'));
  let s = await g.S();
  assert.equal(s.day, 9, 'keeper fixture day');
  assert.equal(s.world.map, 'harbour', 'keeper starts at the harbour');
  assert.equal(s.hauntings.keeper.tonight, true, 'keeper cue is armed');
  assert.equal(s.hauntings.keeper.stage, 'none', 'keeper starts fresh');
  assert.equal(s.clues.includes('keeper_nell'), false, 'Nell clue is not seeded');
  const lit = Object.values(s.rooms).filter(r => r.condition !== 'locked').length;
  assert.equal(lit, 6, 'six rooms are lit in the fixture');
  assert.equal(s.wings.west_wing.state, 'restored', 'the west wing is restored');

  const seen = await use(g, 'nell');
  assert.equal(seen.some(t => t.includes('Old Ned')), true, 'Nell tells the keeper clue');
  s = await g.S();
  assert.equal(s.clues.includes('keeper_nell'), true, 'talking to Nell grants keeper_nell');
  assert.equal(s.flags.keeper_log_1_at > 9 * 1440 + 14 * 60, true, 'first log page is scheduled for the next low tide');
  assert.equal(s.world.props.some(p => p.id === 'keeper_page_1'), false, 'the page has not washed up yet');

  for (let i = 0; i < 40 && (await g.S()).phase !== 3; i++) {
    await press(g.p, 'Tab'); await sleep(300);
    const x = await g.S(); if (x.world.dialog) await talk(g);
  }
  s = await g.S(); assert.equal(s.phase, 3, 'Tab reaches night');
  await enterBy(g, 'door_shore', 'seafront');
  s = await g.S();
  assert.equal(s.world.props.some(p => p.id === 'keeper_page_1'), true, 'the first log page washes up at low tide');
  await use(g, 'keeper_page_1');
  s = await g.S();
  assert.equal(s.clues.includes('keeper_log_1'), true, 'the first page is recovered');
  assert.equal(s.world.props.some(p => p.id === 'keeper_page_2'), false, 'the second page waits for its own low tide');
  assert.equal(s.flags.keeper_log_2_at > 9 * 1440 + 21 * 60, true, 'second log page is scheduled after the next low tide');

  await enterBy(g, 'lighthouse', 'memory_lighthouse');
  s = await g.S(); assert.equal(s.hauntings.keeper.stage, 'active', 'entering the memory starts it');
  await use(g, 'ned', [/Step back/]);
  s = await g.S(); assert.equal(s.hauntings.keeper.stage, 'walked', 'talking to Ned leaves the count to answer');
  await leaveBy(g, 'door_out', 'lighthouse');
  s = await g.S(); assert.equal(s.hauntings.keeper.stage, 'walked', 'retreat keeps the choice');
  await leaveBy(g, 'door_out', 'seafront');
  await enterBy(g, 'lighthouse', 'memory_lighthouse');
  s = await g.S(); assert.equal(s.world.map, 'memory_lighthouse', 're-entered at night');
  await use(g, 'ned', [/Count 6 lit/, /Count 7 lit/]);
  s = await until(g.S, x => x.world.map === 'lighthouse' && freeNow(x), 'keeper solved and returned');
  assert.equal(s.hauntings.keeper.stage, 'resolved', 'keeper resolved');
  assert.equal(s.hauntings.keeper.choice, 'counted', 'keeper choice stored');
  assert.equal(s.hauntings.keeper.tonight, false, 'keeper cue cleared');
  assert.equal(s.relics.includes('keepers_tally'), true, 'keepers_tally relic');
  assert.equal(s.owned_furniture.includes('lens_lamp'), true, 'lens_lamp keepsake');
  assert.equal(s.flags.lighthouse_lit, true, 'lighthouse_lit flag');
  assert.equal(s.flags.rumour_keeper, true, 'rumour_keeper flag');
  await g.p.screenshot({ path: 'build/shots/p6e_keeper.png' });
  assert.deepEqual(g.errors, [], 'browser errors in keeper');
  await g.p.close();
  console.log('A: keeper count and retreat OK');
}

{ // ---- B. dog
  const g = await newPage(save('p6e_dog'));
  let s = await g.S();
  assert.equal(s.world.map, 'room_107', 'dog starts in Room 107');
  assert.equal(s.hauntings.dog.tonight, true, 'dog cue is armed');
  assert.equal(s.hauntings.dog.stage, 'none', 'dog starts fresh');
  await leaveBy(g, 'door_out', 'west');
  await enterBy(g, 'door_107', 'memory_107');
  s = await g.S(); assert.equal(s.hauntings.dog.stage, 'active', 'entering Bramble memory starts it');
  await use(g, 'bramble', [/Step back/]);
  s = await g.S(); assert.equal(s.hauntings.dog.stage, 'walked', 'Bramble waits for the right gesture');
  await leaveBy(g, 'door_out', 'room_107');
  s = await g.S(); assert.equal(s.hauntings.dog.stage, 'walked', 'retreat keeps Bramble waiting');
  await leaveBy(g, 'door_out', 'west');
  await enterBy(g, 'door_107', 'memory_107');
  await use(g, 'bramble', [/Tell him to sit/, /Show him the lead/]);
  s = await until(g.S, x => x.world.map === 'room_107' && freeNow(x), 'dog solved and returned');
  assert.equal(s.hauntings.dog.stage, 'resolved', 'dog resolved');
  assert.equal(s.hauntings.dog.choice, 'lead', 'dog choice stored');
  assert.equal(s.hauntings.dog.tonight, false, 'dog cue cleared');
  assert.equal(s.relics.includes('bramble_tag'), true, 'bramble_tag relic');
  assert.equal(s.owned_furniture.includes('spaniel_portrait'), true, 'spaniel_portrait keepsake');
  assert.equal(s.flags.rumour_dog, true, 'rumour_dog flag');
  await g.p.screenshot({ path: 'build/shots/p6e_dog.png' });
  assert.deepEqual(g.errors, [], 'browser errors in dog');
  await g.p.close();
  console.log('B: dog wrong choice and retreat OK');
}

{ // ---- C. conjuror
  const g = await newPage(save('p6e_conjuror'));
  let s = await g.S();
  assert.equal(s.world.map, 'room_111', 'conjuror starts in Room 111');
  assert.equal(s.hauntings.conjuror.tonight, true, 'conjuror cue is armed');
  assert.equal(s.hauntings.conjuror.stage, 'none', 'conjuror starts fresh');
  await leaveBy(g, 'door_out', 'west');
  await enterBy(g, 'door_111', 'memory_111');
  s = await g.S(); assert.equal(s.hauntings.conjuror.stage, 'active', 'entering Lazenby memory starts it');
  await use(g, 'lazenby');
  s = await g.S(); assert.equal(s.hauntings.conjuror.stage, 'walked', 'Lazenby leaves the order to answer');
  await leaveBy(g, 'door_out', 'room_111');
  s = await g.S(); assert.equal(s.hauntings.conjuror.stage, 'walked', 'retreat keeps the order');
  await leaveBy(g, 'door_out', 'west');
  await enterBy(g, 'door_111', 'memory_111');
  await use(g, 'silk'); await use(g, 'dove_cage'); await use(g, 'lantern');
  s = await g.S(); assert.equal(s.hauntings.conjuror.stage, 'walked', 'wrong order does not resolve');
  assert.equal(s.world.map, 'memory_111', 'wrong order keeps you in the memory');
  await use(g, 'silk'); await use(g, 'lantern'); await use(g, 'dove_cage');
  s = await until(g.S, x => x.world.map === 'room_111' && freeNow(x), 'conjuror solved and returned');
  assert.equal(s.hauntings.conjuror.stage, 'resolved', 'conjuror resolved');
  assert.equal(s.hauntings.conjuror.choice, 'sequence', 'conjuror choice stored');
  assert.equal(s.hauntings.conjuror.tonight, false, 'conjuror cue cleared');
  assert.equal(s.relics.includes('trick_card'), true, 'trick_card relic');
  assert.equal(s.owned_furniture.includes('lazenby_hat'), true, 'lazenby_hat keepsake');
  assert.equal(s.flags.rumour_conjuror, true, 'rumour_conjuror flag');
  await g.p.screenshot({ path: 'build/shots/p6e_conjuror.png' });
  assert.deepEqual(g.errors, [], 'browser errors in conjuror');
  await g.p.close();
  console.log('C: conjuror order and retreat OK');
}

await b.close(); srv.close();
console.log('phase6e: all OK');
