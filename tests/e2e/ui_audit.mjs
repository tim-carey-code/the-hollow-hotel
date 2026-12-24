// UI/UX audit capture: drives one fresh first-run per viewport through
// title → intro dialog → HUD → ledger → request board → pause menu → settings,
// screenshotting each state and recording console errors + window.__hh debug state.
// Output: build/shots/audit_<w>x<h>_<state>.png + build/shots/audit_report.json
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path';

const root = path.resolve('build/web');
const PORT = 8123;
const sizes = [[1920, 1080], [1280, 720], [1024, 600], [800, 600], [844, 390]];
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.ogg': 'audio/ogg', '.json': 'application/json' };
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0]; const f = path.join(root, u === '/' ? 'index.html' : u);
  fs.readFile(f, (e, d) => { if (e) { r.writeHead(404); r.end(); return; } r.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream' }); r.end(d); });
});
await new Promise(res => srv.listen(PORT, res));
const sleep = ms => new Promise(r => setTimeout(r, ms));
const b = await chromium.launch({ executablePath: '/usr/bin/chromium', args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox'] });
fs.mkdirSync('build/shots', { recursive: true });
const report = { port: PORT, sizes: [], errors: [] };
const stateOf = p => p.evaluate(() => {
  const w = window.__hh?.world ?? {};
  return { map: w.map, day: w.day, minute: w.minute, coins: w.coins,
    dialog: w.dialog ? { speaker: w.dialog.speaker, text: (w.dialog.text || '').slice(0, 60), options: w.dialog.options, focus: w.dialog.focus, portrait: w.dialog.portrait, scrollable: !!w.dialog.scrollable } : null,
    board_open: !!w.board_open, board_focus: !!w.board_focus, sound_page: w.sound_page ?? null, credits_page: !!w.credits_page,
    prefs: w.prefs ?? null, text_size: w.text_size ?? null };
});

for (const [w, h] of sizes) {
  const size = `${w}x${h}`; const entry = { size, states: {}, console_errors: [] };
  const ctx = await b.newContext({ viewport: { width: w, height: h } });
  const p = await ctx.newPage();
  p.on('pageerror', e => entry.console_errors.push('pageerror: ' + String(e).slice(0, 200)));
  p.on('console', m => { if (m.type() === 'error') entry.console_errors.push('console: ' + m.text().slice(0, 200)); });
  try {
    await p.goto(`http://127.0.0.1:${PORT}/?e2e=1`);
    p.on('filechooser', fc => {});  // never start a real picker; Playwright cancels it
    await sleep(5000);
    await p.screenshot({ path: `build/shots/audit_${size}_title.png` });
    entry.states.title = await stateOf(p);

    // NOTE: no center click — "Import Save File" sits at the title's visual center in PR7,
    // so click+E triggers the file picker instead of New Game. E alone presses the focused button.
    await p.keyboard.press('KeyE');
    await p.waitForFunction(() => window.__hh && window.__hh.world && window.__hh.world.map === 'lobby', null, { timeout: 60000 });
    await sleep(900);
    await p.screenshot({ path: `build/shots/audit_${size}_dialog.png` });
    entry.states.dialog = await stateOf(p);

    for (let i = 0; i < 3; i++) { await sleep(600); await p.keyboard.press('KeyE'); }
    await sleep(500);
    await p.screenshot({ path: `build/shots/audit_${size}_hud.png` });
    entry.states.hud = await stateOf(p);

    await p.keyboard.press('KeyJ'); await sleep(900);
    await p.screenshot({ path: `build/shots/audit_${size}_ledger.png` });
    entry.states.ledger = await stateOf(p);

    await p.keyboard.press('Escape'); await sleep(400);   // ledger: cancel -> Close (last option)
    await p.keyboard.press('KeyR'); await sleep(600);
    await p.screenshot({ path: `build/shots/audit_${size}_board.png` });
    entry.states.board = await stateOf(p);

    await p.keyboard.press('Escape'); await sleep(400);   // board closed by cancel
    await p.keyboard.press('Escape'); await sleep(700);   // pause menu
    await p.screenshot({ path: `build/shots/audit_${size}_menu.png` });
    entry.states.menu = await stateOf(p);

    for (let i = 0; i < 5; i++) { await p.keyboard.press('ArrowDown'); await sleep(160); }  // to "Sound and settings"
    const before = await stateOf(p);
    await p.keyboard.press('KeyE'); await sleep(800);
    await p.screenshot({ path: `build/shots/audit_${size}_settings.png` });
    entry.states.settings = await stateOf(p);

    // keyboard slider check: master volume down 5% via ArrowLeft
    const prefs0 = (await stateOf(p)).prefs;
    await p.keyboard.press('ArrowLeft'); await sleep(300);
    const prefs1 = (await stateOf(p)).prefs;
    entry.slider_check = { before: prefs0, after: prefs1 };
  } catch (err) {
    entry.error = String(err).slice(0, 300);
    try { await p.screenshot({ path: `build/shots/audit_${size}_FAIL.png` }); } catch {}
  }
  report.sizes.push(entry);
  await ctx.close();
}
fs.writeFileSync('build/shots/audit_report.json', JSON.stringify(report, null, 1));
const bad = report.sizes.filter(e => e.error || (e.console_errors || []).length);
console.log(`audit capture done: ${report.sizes.length} viewports, ${bad.length} with errors${bad.length ? ': ' + bad.map(e => e.size).join(', ') : ''}`);
await b.close(); srv.close();
process.exit(bad.length ? 1 : 0);
