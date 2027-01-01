// Phase 6a: exercise the real Web clock, pauses, arrival, rest, save and doze.
// Save seeds position the clock before two boundaries; the game crosses each one itself.
import assert from 'node:assert/strict';
import { once } from 'node:events';
import fs from 'node:fs/promises';
import http from 'node:http';
import path from 'node:path';
import { performance } from 'node:perf_hooks';
import { chromium } from 'playwright';

const root = path.resolve('build/web-test');
const shots = 'build/shots/phase6a';
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
const server = http.createServer(async (request, response) => {
  const pathname = new URL(request.url, 'http://127.0.0.1').pathname;
  const file = path.resolve(root, `.${pathname === '/' ? '/index.html' : pathname}`);
  try {
    if (pathname === '/favicon.ico') return response.writeHead(204).end();
    if (!file.startsWith(root + path.sep)) throw new Error('outside export root');
    const bytes = await fs.readFile(file);
    response.writeHead(200, { 'content-type': types[path.extname(file)] ?? 'application/octet-stream' });
    response.end(bytes);
  } catch {
    response.writeHead(404).end();
  }
});

const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
let browser, page;
const errors = [];
const state = () => page.evaluate(() => window.__hh);
function hasProp(s, id) { return s.world?.props?.some(p => p.id === id); }
const free = s => s.world?.map && !s.world.flow && !s.world.dialog && s.ui_open === 0;
async function until(condition, label, timeout = 20000) {
  const deadline = Date.now() + timeout;
  let s;
  do {
    s = await state();
    if (s && condition(s)) return s;
    await sleep(35);
  } while (Date.now() < deadline);
  throw new Error(`Timed out: ${label} (${s?.day}, ${s?.minute}, ${s?.world?.map}, ${s?.world?.dialog?.text})`);
}
const key = (k, delay = 65) => page.keyboard.press(k, { delay });
const shot = name => page.screenshot({ path: `${shots}/${name}.png` });

async function choose(label) {
  const matches = option => typeof label === 'string' ? option === label : label.test(option);
  let s = await until(s => s.world?.dialog?.options?.some(matches), `choice ${label}`);
  const index = s.world.dialog.options.findIndex(matches);
  while (s.world.dialog.focus !== index) {
    const previous = s.world.dialog.focus;
    const down = (index - previous + s.world.dialog.options.length) % s.world.dialog.options.length;
    await key(down <= s.world.dialog.options.length / 2 ? 'KeyS' : 'KeyW');
    s = await until(s => s.world?.dialog?.focus !== previous && s.world?.dialog?.options?.some(matches), `focus ${label}`);
  }
  await key('KeyE');
}

async function moveAxis(axis, target) {
  const [neg, pos] = axis === 0 ? ['KeyA', 'KeyD'] : ['KeyW', 'KeyS'];
  for (let i = 0; i < 120; ++i) {
    const s = await state();
    const distance = target - s.world.player[axis];
    if (Math.abs(distance) <= 3) return;
    await key(distance > 0 ? pos : neg, Math.max(20, Math.min(140, Math.abs(distance) * 6)));
    await sleep(65);
  }
  throw new Error(`Could not walk axis ${axis} to ${target}`);
}

async function interact(id) {
  const s = await until(s => free(s) && hasProp(s, id), `ready at ${id}`);
  const [x, y] = s.world.props.find(p => p.id === id).stand;
  await moveAxis(1, s.world.lane);
  await moveAxis(0, x);
  await moveAxis(1, y);
  await key('KeyE');
}

async function saveSeed(s, minute, location = s.location) {
  // phase/world/UI are debug observations, not part of the saved game.
  const { phase, world, fps, ui_open, objective, caption, ...save } = s;
  await page.evaluate(seed => { window.__hh_cmd = 'load:' + JSON.stringify(seed); }, { ...save, minute, location });
}

async function expectPaused(label) {
  const before = await state();
  await sleep(2300); // > 3 normal or > 1 relaxed minutes
  const after = await state();
  assert.equal(after.day, before.day, `${label}: day`);
  assert.equal(after.minute, before.minute, `${label}: minute`);
  assert.deepEqual(after.fired_today, before.fired_today, `${label}: timed events`);
}

async function measureCadence() {
  const before = await state();
  const boundary = await until(s => free(s) && s.minute > before.minute, 'clock reaches a minute boundary');
  const start = performance.now();
  await until(s => free(s) && s.minute >= boundary.minute + 3, 'clock advances three game minutes');
  return (performance.now() - start) / 3;
}

try {
  await fs.mkdir(shots, { recursive: true });
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || '/usr/bin/chromium', args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox'] });
  page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
  page.on('console', m => { if (m.type() === 'error') errors.push(m.text()); });
  page.on('pageerror', e => errors.push(e.message));
  page.on('requestfailed', r => { if (r.failure()?.errorText !== 'net::ERR_ABORTED') errors.push(`${r.url()}: ${r.failure()?.errorText}`); });
  page.on('response', r => { if (!r.ok()) errors.push(`${r.status()} ${r.url()}`); });

  const url = `http://127.0.0.1:${server.address().port}/?e2e=1`;
  await page.goto(url);
  await until(s => s.minute === 420, 'title ready', 60000);
  await page.locator('canvas').focus();
  await key('KeyE');
  const intro = await until(s => s.world?.map === 'lobby' && s.ui_open > 0 && s.world.dialog, 'intro dialogue');
  assert.equal(intro.minute, 420);
  await expectPaused('intro dialogue holds the clock');
  await shot('01_intro');
  for (let i = 0; i < 20; i++) {
    const s = await state();
    if (free(s)) break;
    if (s.world.dialog) await key('KeyE');
    await sleep(150);
  }
  await until(s => free(s) && s.minute >= 422, 'the clock runs without input after dialogue');

  await key('KeyJ');
  await until(s => s.ui_open > 0 && s.world.dialog?.options?.includes('Close'), 'ledger is open');
  await expectPaused('ledger holds the clock');
  await choose('Close');
  await until(free, 'ledger closed');

  // Override visibility, not the game's clock. The real visibilitychange listener handles it.
  await page.evaluate(() => {
    Object.defineProperty(document, 'hidden', { configurable: true, value: true });
    document.dispatchEvent(new Event('visibilitychange'));
  });
  await sleep(180); // permit the debug feed to publish the first hidden frame
  await expectPaused('hidden page holds the clock');
  const hiddenMinute = (await state()).minute;
  await page.evaluate(() => {
    delete document.hidden;
    document.dispatchEvent(new Event('visibilitychange'));
  });
  await until(s => s.minute > hiddenMinute, 'visible page resumes');
  const normalCadence = await measureCadence();

  await key('Tab');
  const noon = await until(s => s.phase === 1 && free(s), 'Tab reaches afternoon');
  assert.equal(noon.minute, 720, 'test-only phase advance lands at noon');
  assert.equal(noon.arrival.status, 'none', 'no arrival at noon');
  assert.deepEqual(noon.fired_today, ['shop_open']);
  await saveSeed(noon, 804);
  const justBefore = await until(s => free(s) && s.minute >= 804 && s.minute < 810, 'live gameplay before 13:30');
  assert.equal(justBefore.arrival.status, 'none');
  assert(!hasProp(justBefore, 'guest_waiting'));
  const arrived = await until(s => s.arrival.status === 'waiting' && hasProp(s, 'guest_waiting'), 'guest appears at the desk');
  assert.equal(arrived.minute, 810);
  assert.deepEqual(arrived.fired_today, ['shop_open', 'arrivals']);
  await shot('02_arrival');

  await interact('guest_waiting');
  await choose(/^Show to Room 101\b/);
  const checkedIn = await until(s => free(s) && s.rooms.room_101.condition === 'occupied', 'guest assigned');

  await key('Escape');
  const menu = await until(s => s.world.dialog?.options?.includes('Clock speed: Normal'), 'clock-speed setting in pause menu');
  await expectPaused('pause menu holds the clock');
  const saveBeforeClock = (await state()).save_count;
  await choose('Clock speed: Normal');
  await until(s => s.settings.clock_speed === 'relaxed' && s.world.dialog?.options?.includes('Clock speed: Relaxed') &&
    s.save_count === saveBeforeClock + 1, 'Relaxed selected and saved immediately');
  await choose('Resume');
  await until(s => free(s) && s.save_count === saveBeforeClock + 1, 'resume after clock change adds no second write');
  // Leave time for Godot's browser storage to sync before destroying the page.
  await until(s => s.minute >= menu.minute + 2, 'live clock keeps running after changing clock speed');
  await page.reload();
  await until(s => s.minute === 420 && !s.world?.map, 'title reloaded', 60000);
  await page.locator('canvas').focus();
  await key('KeyE');
  const reloaded = await until(s => free(s) && s.world.map === 'lobby', 'continue from the saved afternoon');
  assert(reloaded.minute >= menu.minute && reloaded.minute < menu.minute + 3, 'save keeps the mid-day minute');
  assert.equal(reloaded.settings.clock_speed, 'relaxed');
  assert.deepEqual(reloaded.fired_today, arrived.fired_today);
  assert.deepEqual(reloaded.arrival, checkedIn.arrival, 'reload does not spawn a second guest');
  assert.deepEqual(reloaded.stays, checkedIn.stays, 'the same stay survives reload');
  const relaxedCadence = await measureCadence();
  const ratio = relaxedCadence / normalCadence;
  assert(ratio > 1.5 && ratio < 2.75, `Relaxed runs at about half speed: ${normalCadence.toFixed()} vs ${relaxedCadence.toFixed()} ms/minute`);

  await interact('rest_bench');
  const rest = await until(s => s.world.dialog?.options?.includes('Rest until night (21:00)'), 'lobby bench offers night rest');
  assert(rest.world.dialog.options.includes('Rest until evening (17:00)'));
  await choose('Rest until night (21:00)');
  const night = await until(s => free(s) && s.phase === 3, 'rest reaches night');
  assert(night.minute >= 1260 && night.minute <= 1261);
  assert.deepEqual(night.fired_today, ['shop_open', 'arrivals', 'asks_afternoon', 'evening', 'shop_close', 'asks_evening', 'night']);
  await shot('03_after_rest');

  // Phase 6a follow-up: with nothing pending, 23:00 is silent. 23:00 to 01:00 is 120 game minutes of real clock.
  assert.equal(night.haunt_tonight, false); assert.equal(night.hauntings.porter?.tonight ?? false, false);
  assert(!/before 01:00/.test(night.objective), 'no haunting line when nothing is pending: ' + night.objective);
  await saveSeed({ ...night, settings: { ...night.settings, clock_speed: 'normal' } }, 1375);
  await until(s => free(s) && s.minute >= 1375 && s.minute < 1380, 'live night clock before 23:00');
  let quietCaption = '', quietToast = '', quietAmber = false, t1 = 0, t2 = 0, lateAt = 0;
  const quietEnd = Date.now() + 240000;
  for (;;) {
    const s = await state();
    if (s.caption && !/strikes one/.test(s.caption)) quietCaption = s.caption;   // dozing at 01:00 is captioned either way
    if (/getting on/.test(s.world?.toast ?? '')) quietToast = s.world.toast;
    if (s.world?.clock_late) quietAmber = true;
    if (!t1 && s.minute >= 1380 && s.day === night.day) { t1 = performance.now(); lateAt = s.minute; assert(s.fired_today.includes('late'), "'late' still passes on a quiet night"); }
    if (s.day === night.day + 1) { t2 = performance.now(); break; }
    if (Date.now() > quietEnd) throw new Error('night never ended: ' + JSON.stringify([s.day, s.minute]));
    await sleep(30);
  }
  assert.equal(quietCaption, '', 'no 23:00 caption when nothing is pending');
  assert.equal(quietToast, '', 'no 23:00 toast when nothing is pending');
  assert.equal(quietAmber, false, 'the HUD clock stays gold when nothing is pending');
  const lateSpan = t2 - t1, expected = (1500 - lateAt) * normalCadence;
  assert(Math.abs(lateSpan / expected - 1) < 0.25, `23:00 -> 01:00 takes about 120 x cadence: ${lateSpan.toFixed()} ms vs ${expected.toFixed()} ms`);
  console.log(`23:00 -> 01:00 took ${(lateSpan / 1000).toFixed(1)} s (${(lateSpan / (1500 - lateAt)).toFixed()} ms/min, normal cadence ${normalCadence.toFixed()} ms/min)`);
  await until(s => free(s) && s.world.map === 'owner', 'awake in the owner quarters');

  // Preserve a normal active stay that is not due to check out tomorrow, so any
  // change to cash or its contents would be a doze penalty, not ordinary settlement.
  const stays = structuredClone(night.stays);
  const stayId = night.rooms.room_101.stay_id;
  stays[stayId].checkout_day = night.day + 2;
  const lateSave = { ...night, stays, carrying: 'candle', clues: ['clue_ledger'],
    fired_today: [...night.fired_today, 'guest_leaves'] };
  await saveSeed(lateSave, 1496);
  const late = await until(s => free(s) && s.minute >= 1496, 'awake before 01:00');
  assert.equal(late.day, night.day);
  const woke = await until(s => free(s) && s.day === late.day + 1 && s.world.map === 'owner', 'doze wakes the player in their own room');
  assert(woke.minute >= 420 && woke.minute <= 421);
  assert(hasProp(woke, 'owner_bed') && hasProp(woke, 'rest_chair'));
  assert.equal(woke.world.toast, 'You wake in your own bed. Someone put a blanket over you.');
  assert.equal(woke.last_settled_day, late.day);
  assert.equal(woke.cash, late.cash);
  assert.equal(woke.carrying, late.carrying);
  assert.deepEqual(woke.clues, late.clues);
  assert.deepEqual(woke.stays, late.stays);
  assert.deepEqual(woke.fired_today, [], 'the next day starts with a fresh event ledger');
  await shot('04_doze_wake');
  await until(s => s.minute >= woke.minute + 2, 'clock runs again after waking');
  assert.equal((await state()).day, woke.day, 'doze settled once');

  await interact('rest_chair');
  await choose('Rest until evening (17:00)');
  const evening = await until(s => free(s) && s.phase === 2, 'armchair rest reaches evening');
  assert(evening.minute >= 1020 && evening.minute <= 1021);
  assert.deepEqual(evening.fired_today, ['shop_open', 'boat', 'arrivals', 'asks_afternoon', 'evening'], 'resting fires each skipped event once, including the 6c boat and 6d requests');
  await interact('rest_chair');
  const laterRest = await until(s => s.world.dialog?.options?.includes('Rest until night (21:00)'), 'armchair offers remaining rest time');
  assert(!laterRest.world.dialog.options.includes('Rest until evening (17:00)'));
  await choose('Never mind');
  await until(free, 'cancel rest');
  assert.equal((await state()).phase, 2);
  assert.deepEqual(errors, [], 'browser errors');
  console.log(`PHASE 6A E2E OK; ${normalCadence.toFixed()} normal, ${relaxedCadence.toFixed()} relaxed ms/game-minute; screenshots: ${shots}`);
} catch (e) {
  if (page) {
    await shot('FAIL').catch(() => {});
    await fs.writeFile(`${shots}/FAIL.json`, JSON.stringify(await state().catch(() => null), null, 2)).catch(() => {});
  }
  console.error(e, errors);
  process.exitCode = 1;
} finally {
  await browser?.close();
  server.close();
}
