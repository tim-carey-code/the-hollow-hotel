// Phase 6f release checks in a real browser: larger text, request-board keyboard focus,
// Reduce flashes on spirits, and save download + file-picker import.
import { chromium, firefox, webkit } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';

const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png','.pck':'application/octet-stream' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root, u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8102);
const kind = process.env.HH_BROWSER || 'chromium';
const engine = { chromium, firefox, webkit }[kind] || chromium;
const launch = kind === 'chromium'
  ? { executablePath: process.env.CHROMIUM_PATH || '/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] }
  : {};
const b = await engine.launch(launch);
const ctx = await b.newContext({ viewport:{width:1280,height:720}, acceptDownloads:true });
const p = await ctx.newPage();
const errors=[]; p.on('console',m=>{ if(m.type()==='error') errors.push(m.text()); }); p.on('pageerror',e=>errors.push(String(e)));
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const S = () => p.evaluate(() => window.__hh);
const cmd = c => p.evaluate(c => { window.__hh_cmd = c; }, c);
const press = async (k, n=1) => { for(let i=0;i<n;i++){ await p.keyboard.press(k,{delay:60}); await sleep(120); } };
const until = async (cond, label, ms=30000) => { const end=Date.now()+ms; let s; while(Date.now()<end){ s=await S(); if(s && cond(s)) return s; await sleep(40); } throw new Error(`timeout: ${label} (${JSON.stringify(s&&{map:s.world?.map,page:s.world?.sound_page,prefs:s.world?.prefs,board:s.world?.board_open,focus:s.world?.board_focus})})`); };
const boot = async () => { await p.goto('http://localhost:8102/?e2e=1'); await p.waitForFunction(()=>window.__hh?.world?.prefs, null, {timeout:60000}); await sleep(800); };
const row = async id => { for(let i=0;i<16;i++){ if((await S()).world.sound_page===id) return; await press('KeyS'); } throw new Error('no settings row '+id); };
const titleChoose = async label => {
  const s = await until(x => x.world?.title?.focus >= 0 && (x.world.title.options || []).includes(label), 'title option ' + label);
  const t = s.world.title;
  const steps = (t.options.indexOf(label) - t.focus + t.options.length) % t.options.length;
  await press('ArrowDown', steps); await press('Enter');
};
const loadFixture = async name => {
  const text = fs.readFileSync(`build/saves/${name}.json`,'utf8');
  await cmd('load:' + text);
  await until(s => s.world.map && s.ui_open === 0, 'fixture '+name);
  await sleep(800);   // let the map-entry fade release the controls
};
fs.mkdirSync('build/shots',{recursive:true});

// A. Larger text is a live setting and survives a reload.
await boot();
await titleChoose('Sound and settings');
await until(s => s.world.sound_page, 'settings page opens');
await row('large_text'); await press('KeyE');
let s = await until(x => x.world.prefs.large_text === true && x.text_size === 14, 'large text applies live');
await p.screenshot({ path:'build/shots/phase6f_large_text.png' });
await press('Escape'); await until(x => !x.world.sound_page, 'settings closes');
await titleChoose('Credits');     // Credits sits below Sound and settings.
await until(x => x.world.credits_page === true, 'credits opens from the title');
await p.screenshot({ path:'build/shots/phase6f_credits.png' });
await press('Escape'); await until(x => !x.world.credits_page, 'credits closes');
await boot();
s = await S();
assert.equal(s.world.prefs.large_text, true, 'large text survives reload');
assert.equal(s.text_size, 14, 'large text is still applied after reload');
console.log('A: larger text applies live and persists');

// B. Keyboard focus can sit on the request board; Escape closes the board, not the pause menu.
await loadFixture('p6d_ivy_visit1');
await press('KeyR');
s = await until(x => x.world.board_open && x.world.board_focus === true, 'request board receives focus');
await p.screenshot({ path:'build/shots/phase6f_board_focus.png' });
await press('Escape');
s = await until(x => !x.world.board_open && !x.world.dialog, 'Escape closes only the board');
console.log('B: request board focus and Escape close');

// C. Reduce flashes removes the spirit pulse and its sparkles/dissolve burst.
await loadFixture('p6d_ivy_visit1');
await cmd('spawn:char_eleanor,340,230');
s = await until(x => x.world.spirit_pulse > 0 && x.world.spirit_motes === true, 'spirit sparkles by default');
await cmd('flashes:1');
s = await until(x => x.world.spirit_pulse === 0 && x.world.spirit_motes === false, 'reduce flashes stops pulse and sparkles');
await cmd('flashes:0');
s = await until(x => x.world.spirit_pulse > 0 && x.world.spirit_motes === true, 'sparkles return when reduced flashes is off');
console.log('C: reduce flashes covers ghost pulse and sparkles');

// D. Save export downloads a real JSON file and import accepts it through the browser file picker.
await loadFixture('p6d_ivy_visit1');
const before = await S();
await press('Escape');
const menu = await until(x => x.world.dialog?.options?.some(o => /Export save file/.test(o)), 'pause menu');
const exportIndex = menu.world.dialog.options.findIndex(o => /Export save file/.test(o));
const exportSteps = (exportIndex - menu.world.dialog.focus + menu.world.dialog.options.length) % menu.world.dialog.options.length;
for (let i = 0; i < exportSteps; i++) await press('KeyS');
const downloadPromise = p.waitForEvent('download', { timeout:15000 });
await press('KeyE');
const download = await downloadPromise;
const exportedPath = path.resolve('build/shots/phase6f_export.json');
await download.saveAs(exportedPath);
const exported = JSON.parse(fs.readFileSync(exportedPath,'utf8'));
assert.equal(download.suggestedFilename(), 'hollow-hotel-save.json');
assert.equal(exported.version, 6, 'exported save is v6');
assert.equal(exported.day, before.day, 'exported day matches the played save');
assert.equal(exported.cash, before.cash, 'exported cash matches the played save');

await loadFixture('p6e_keeper');
assert.notEqual((await S()).world.map, 'room_103', 'state changed before import');
await p.reload();
await p.waitForFunction(()=>window.__hh?.world?.prefs, null, {timeout:60000});
await sleep(800);
// Cancel and invalid-file feedback on the title, then the valid import.
let chooserPromise = p.waitForEvent('filechooser', { timeout:15000 });
await titleChoose('Import Save File');
let chooser = await chooserPromise;
await (await chooser.element()).dispatchEvent('cancel');
await until(x => x.world?.title?.message === 'Save import cancelled.', 'cancelled import feedback');
const invalidPath = path.resolve('build/shots/phase6f_invalid.json');
fs.writeFileSync(invalidPath, '{}');
chooserPromise = p.waitForEvent('filechooser', { timeout:15000 });
await titleChoose('Import Save File');
chooser = await chooserPromise;
await chooser.setFiles(invalidPath);
await until(x => x.world?.title?.message === 'That file is not a valid Hollow Hotel save.', 'invalid import feedback');
// A selection delivered after the 400 ms focus fallback must still import, not be discarded.
chooserPromise = p.waitForEvent('filechooser', { timeout:15000 });
await titleChoose('Import Save File');
chooser = await chooserPromise;
await p.evaluate(() => window.dispatchEvent(new Event('focus')));
await until(x => x.world?.title?.message === 'Save import cancelled.', 'late selection cancels after focus timeout');
await chooser.setFiles(exportedPath);
await until(x => x.world.map && x.ui_open === 0, 'imported save loads into the game', 60000);
s = await S();
assert.equal(s.day, before.day, 'import restores the exported day');
assert.equal(s.cash, before.cash, 'import restores the exported cash');
assert.deepStrictEqual(errors, [], 'no console errors in release checks');
console.log('D: browser save download and file-picker import');
console.log('phase6f: all OK (' + kind + ')');
await b.close(); srv.close();
