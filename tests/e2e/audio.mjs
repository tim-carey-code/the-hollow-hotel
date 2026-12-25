// Sound in the real web build: measures the signal that reaches the speakers, not what the game thinks it plays.
// Covers silence before input, the settings page from the title and the pause menu, reload, captions, scares,
// the worst-case peak, the hidden tab, quit-to-title ambience, music memory and console errors. Plan: docs/AUDIO_PLAN.md section 10.
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});});
const port = await new Promise((resolve, reject) => { srv.once('error', reject); srv.listen(0, '127.0.0.1', () => resolve(srv.address().port)); });
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const night = JSON.parse(fs.readFileSync('build/saves/night2.json','utf8'));
const catalog = JSON.parse(fs.readFileSync('data/audio.json','utf8'));
const captioned = Object.entries(catalog.sounds).filter(([,s]) => s.caption);

const b = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox','--js-flags=--expose-gc'] });
const ctx = await b.newContext({ viewport:{width:1280,height:720} });
await ctx.addInitScript(() => {
  // Every node wired to the speakers also feeds a recorder that keeps the loudest sample since the last reset.
  window.__peak = 0; window.__buffers = [];
  const conn = AudioNode.prototype.connect;
  AudioNode.prototype.connect = function (dest, ...rest) {
    if (dest instanceof AudioDestinationNode) {
      const c = dest.context;
      if (!c.__tap) {
        const an = c.createAnalyser(); an.fftSize = 32768; const buf = new Float32Array(32768);
        // Godot sends six channels. Fold to stereo first, as the browser does for speakers: an analyser
        // folds six straight to mono, which reads 3 dB too loud.
        const st = c.createGain(); st.channelCount = 2; st.channelCountMode = 'explicit'; conn.call(st, an); c.__tap = st;
        setInterval(() => { an.getFloatTimeDomainData(buf); for (const v of buf) { const a = Math.abs(v); if (a > window.__peak) window.__peak = a; } }, 100);
      }
      conn.call(this, c.__tap);
    }
    return conn.call(this, dest, ...rest);
  };
  const make = BaseAudioContext.prototype.createBuffer;
  BaseAudioContext.prototype.createBuffer = function (...a) {
    const x = make.apply(this, a);
    if (x.duration > 1) window.__buffers.push({ ref: new WeakRef(x), seconds: x.duration, bytes: x.length * x.numberOfChannels * 4 });
    return x;
  };
});
const p = await ctx.newPage();
const errors = [];
p.on('console', m => { if (m.type()==='error') errors.push(m.text()); }); p.on('pageerror', e => errors.push(String(e)));
const S = () => p.evaluate(() => window.__hh);
const cmd = c => p.evaluate(c => { window.__hh_cmd = c; }, c);
const press = async (k, n = 1) => { for (let i = 0; i < n; i++) { await p.keyboard.press(k, { delay: 60 }); await sleep(120); } };
const until = async (cond, label, ms = 30000) => {
  const end = Date.now() + ms; let s;
  while (Date.now() < end) { s = await S(); if (s && cond(s)) return s; await sleep(40); }
  throw new Error(`timeout: ${label} (${JSON.stringify(s?.world?.prefs)} page ${s?.world?.sound_page} captions ${JSON.stringify(s?.world?.captions)})`);
};
const db = x => x > 0 ? 20 * Math.log10(x) : -Infinity;
const peak = async (ms, before = async () => {}) => {      // loudest sample while `before` runs and for ms after
  await sleep(900); await p.evaluate(() => { window.__peak = 0; }); await before(); await sleep(ms);
  return db(await p.evaluate(() => window.__peak));
};
const live = () => p.evaluate(async () => {
  for (let i = 0; i < 5; i++) { gc(); await new Promise(r => setTimeout(r, 30)); }
  return window.__buffers.filter(o => o.ref.deref()).map(o => ({ seconds: o.seconds, bytes: o.bytes }));
});
const boot = async () => {
  await p.goto(`http://127.0.0.1:${port}/?e2e=1`);
  await p.waitForFunction(() => window.__hh?.world?.prefs, null, { timeout: 60000 }); await sleep(800);
};
const load = async mods => { await cmd('load:' + JSON.stringify({ ...night, ...mods })); await sleep(300); await until(s => s.world.map, 'save loaded'); await sleep(1200); };
const row = async id => {                                   // move to a row of the open page with the keyboard
  for (let i = 0; i < 14; i++) { if ((await S()).world.sound_page === id) return; await press('KeyS'); await sleep(120); }
  throw new Error('no row ' + id);
};

// ---- A. title: silent until the player does something, and the settings page is there
await boot();
assert.equal(await peak(1500), -Infinity, 'silent before the first key press');
const title = await until(x => x.world?.title?.focus >= 0 && (x.world.title.options || []).includes('Sound and settings'), 'title options');
const soundSteps = (title.world.title.options.indexOf('Sound and settings') - title.world.title.focus + title.world.title.options.length) % title.world.title.options.length;
await press('ArrowDown', soundSteps); await press('Enter');
await until(s => s.world.sound_page, 'the page opens from the title');
await row('music'); await press('KeyA', 4);
await row('reduce_loud'); await press('KeyE');
await row('master');
let s = await until(x => Math.abs(x.world.prefs.music - 0.8) < 0.001 && x.world.prefs.reduce_loud === true, 'slider and toggle take effect');
await p.screenshot({ path: 'build/shots/audio_settings_title.png' });
await press('Escape'); await until(x => !x.world.sound_page, 'Escape closes the page');
await sleep(1500);
await p.screenshot({ path: 'build/shots/audio_title.png' });

// ---- B. settings survive a reload, New Game and an imported save that carries old settings
await boot(); s = await S();
assert(Math.abs(s.world.prefs.music - 0.8) < 0.001 && s.world.prefs.reduce_loud, 'settings survive a reload');
await press('Enter'); await until(x => x.world.map, 'New Game');
assert((await S()).world.prefs.reduce_loud, 'settings survive New Game');
await boot();                                                // the intro is still open; a save is only ever loaded from the title
await load({ settings: { ...night.settings, sound: false, captions: false } });
s = await S(); assert(s.world.prefs.reduce_loud && s.world.prefs.sound && s.world.prefs.captions, 'an imported save does not change settings');
console.log('A, B: title page, reload, New Game and import OK');

// ---- C. captions
for (const [id, def] of captioned) {
  await cmd('sfx:' + id); await until(x => (x.world.captions || []).includes(def.caption), 'caption for ' + id, 5000);
}
await until(x => !(x.world.captions || []).length, 'captions clear by themselves', 20000);
await cmd('sfx:ferry_horn,mirror_sting');
await until(x => [catalog.sounds.ferry_horn.caption, catalog.sounds.mirror_sting.caption].every(c => x.world.captions.includes(c)), 'two cues in one frame give two captions', 5000);
await p.screenshot({ path: 'build/shots/audio_captions.png' });
console.log(`C: ${captioned.length} captions and two at once OK`);

// ---- D. scares: heard over a full pool, softer when reduced. The pause menu route sets the switches.
const openPage = async () => {
  await until(x => x.ui_open === 0, 'free to open the menu'); await press('Escape');
  const m = await until(x => x.world.dialog?.options?.some(o => /Sound and settings/.test(o)), 'pause menu lists the page');
  const steps = (m.world.dialog.options.findIndex(o => /Sound and settings/.test(o)) - m.world.dialog.focus + m.world.dialog.options.length) % m.world.dialog.options.length;
  await press('KeyS', steps); await press('KeyE');
  await until(x => x.world.sound_page, 'the page opens from the pause menu');
};
const closePage = async () => {
  await press('Escape'); await until(x => !x.world.sound_page, 'page closed'); await sleep(300);
  for (let i = 0; i < 4 && (await S()).ui_open > 0; i++) { await press('Escape'); await sleep(200); }
};
const set = async (id, key, n = 1) => { await openPage(); await row(id); await press(key, n); await closePage(); };
await openPage(); await row('music'); await press('KeyA', 16); await row('ambience'); await press('KeyA', 20); await closePage();
assert.equal((await S()).world.prefs.music, 0, 'music slider reaches zero');
await sleep(1500);
assert.equal(await peak(1500), -Infinity, 'music and ambience at zero are silent');
const soft = await peak(2500, () => cmd('sfx:mirror_sting'));
await set('reduce_loud', 'KeyE');
const full = await peak(2500, () => cmd('sfx:mirror_sting'));
console.log(`D: scare peak ${full.toFixed(1)} dBFS, reduced ${soft.toFixed(1)}`);
const file = -6.6;                                         // true peak of assets/audio/sting.ogg; update when S2 replaces it
assert(Math.abs(full - (file + catalog.sounds.mirror_sting.db)) < 1, 'the meter reads what the file and its level add up to');
assert(full - soft > 4 && full - soft < 8, 'reduced scares are about 6 dB softer');
const crowd = captioned.map(([id]) => id).filter(id => id !== 'mirror_sting' && id !== 'lamp_out').slice(0, 9).join(',');
const over = await peak(2500, () => cmd('sfx:' + crowd + ',mirror_sting'));
assert(over >= full - 3, `a scare is heard when every voice is busy (${over.toFixed(1)})`);

// ---- E. the loudest moment the game can make, with every slider at 100
await openPage(); await row('music'); await press('KeyD', 20); await row('ambience'); await press('KeyD', 20); await closePage();
s = await S(); for (const k of ['master','music','ambience','sfx','ui']) assert.equal(s.world.prefs[k], 1, k + ' back at 100');
await sleep(2000);
let worst = -Infinity;
for (let i = 0; i < 3; i++) worst = Math.max(worst, await peak(3000, () => cmd('sfx:mirror_sting,lamp_out,ferry_horn,harbour_bell,reception_bell,door_opens_itself,door,coin')));
console.log(`E: worst-case peak ${worst.toFixed(1)} dBFS`);
assert(worst <= -1, 'the worst stack stays under -1 dBFS');

// ---- F. hidden tab, and the mute switch
const hide = h => p.evaluate(h => { Object.defineProperty(document, 'hidden', { value: h, configurable: true }); document.dispatchEvent(new Event('visibilitychange')); }, h);
const playing = await peak(2000); assert(playing > -60, 'the night has sound: ' + playing);
await hide(true); await sleep(1200); assert.equal(await peak(1500), -Infinity, 'silent while the tab is hidden');
await hide(false); await sleep(800); assert(await peak(2000) > -60, 'sound returns with the tab');
await set('sound', 'KeyE'); await sleep(1200);
assert.equal(await peak(1500, () => cmd('sfx:mirror_sting')), -Infinity, 'Sound off is silent, scares included');
await set('sound', 'KeyE');
console.log(`F: night plays at ${playing.toFixed(1)} dBFS peak; hidden tab and mute are silent`);

const pending = { haunt_tonight: false, hauntings: { piano: { stage: 'none', tonight: true, choice: '' } } };
const quiet = { haunt_tonight: false, hauntings: {} };

// ---- G. the title keeps the music cue but drops map ambience and the unease layer.
const quitToTitle = async () => {
  await until(x => x.ui_open === 0, 'free to quit');
  await press('Escape');
  await until(x => x.world.dialog?.options?.includes('Resume'), 'pause menu');
  await press('ArrowUp');
  await until(x => x.world.dialog?.options?.[x.world.dialog.focus] === 'Quit to title', 'Quit to title focused');
  await press('KeyE');
  await until(x => x.world.dialog?.options?.includes('Save and quit'), 'quit confirmation');
  await press('ArrowUp');
  await until(x => x.world.dialog?.options?.[x.world.dialog.focus] === 'Save and quit', 'Save and quit focused');
  await press('KeyE');
  await until(x => x.world?.title?.focus >= 0 && x.world.title.options?.[x.world.title.focus] === 'Continue', 'title after quit', 20000);
};
await set('music', 'KeyA', 20);
assert.equal((await S()).world.prefs.music, 0, 'music muted to hear only room ambience');
await load({ minute: 1300, ...quiet, location: { map: 'owner', x: 320, y: 280 } });
const room = await S();
assert.equal(room.world.music, 'night_base', 'owner at night has night_base');
assert.equal(room.world.unease, false, 'owner is a safe room');
const roomPeak = await peak(2000);
assert(roomPeak > -60, 'owner fire is audible: ' + roomPeak);
assert(room.world.beds && room.world.beds.fire > 0 && room.world.beds.rain > 0,
  'owner reports its fire and rain beds: ' + JSON.stringify(room.world.beds));
await quitToTitle();
await sleep(1500);
assert.equal(await peak(1500), -Infinity, 'fire and rain do not follow to the title');
let t = await S();
assert.deepEqual(t.world.beds, {}, 'the title clears every room bed');
assert.equal(t.world.music, 'night_base', 'music persists on the title');
assert.equal(t.world.unease, false, 'unease does not persist on the title');
await press('KeyE');
await until(x => !x.world?.title && x.world.map === 'owner' && x.world.beds?.fire > 0,
  'Continue returns to the owner quarters with its beds', 20000);
await sleep(1200);
assert(await peak(1500) > -60, 'the owner fire returns after Continue');
const back = await S();
assert(back.world.beds.fire > 0 && back.world.beds.rain > 0,
  'Continue restores the fire and rain beds: ' + JSON.stringify(back.world.beds));
await load({ minute: 1300, ...pending, flags: { ...night.flags, seen_hall: true }, location: { map: 'hall', x: 320, y: 280 } });
await until(x => x.world.map === 'hall' && x.world.music === 'night_base' && x.world.unease === true,
  'the hall with a pending haunting plays the unease layer', 10000);
await quitToTitle();
await sleep(300);
t = await S();
assert.equal(t.world.unease, false, 'unease stops when the hall quits to the title');
assert.equal(t.world.music, 'night_base', 'night music keeps playing after leaving the hall');
console.log('G: the title fades room ambience, stops unease and keeps the music');

// ---- H. music memory: only the requested cue(s) are retained after the crossfade.
for (const [map, minute, haunt, music, unease] of [
  ['hall', 600, pending, 'hotel_day', false],
  ['hall', 1300, pending, 'night_base', true],
  ['lobby', 1300, pending, 'night_base', false],
  ['hall', 1300, pending, 'night_base', true],
  ['owner', 1300, pending, 'night_base', false],
  ['hall', 1300, quiet, 'night_base', false],
]) {
  await load({ minute, ...haunt, location: { map, x: 320, y: 280 } });
  await until(s => s.world.map === map && s.world.music === music && s.world.unease === unease,
    `${map} at ${minute}: ${music}, unease ${unease}`, 5000);
  await sleep(2000);
  const held = await live();
  const total = held.reduce((n, x) => n + x.bytes, 0);
  const long = held.filter(x => x.seconds > 20);
  assert.equal(long.length, unease ? 2 : 1, `${map}: only playing cues stay in memory: ${JSON.stringify(long)}`);
  assert(total < 96e6, `${map}: under the 96 MB decoded budget`);
  console.log(`H: ${map} at ${minute}, ${long.length} music track(s) held, ${(total / 1e6).toFixed(0)} MB decoded`);
}

assert.deepEqual(errors, [], 'no browser errors');
await b.close(); srv.close();
console.log('AUDIO OK');
