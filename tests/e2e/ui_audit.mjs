// UI/UX audit: drives one fresh first-run per viewport through
// title → intro dialog → HUD → speakerless scroll text → ledger → request board → pause menu → settings,
// screenshotting each state and asserting focus, hints, feedback and console health.
// Output: build/shots/audit_<w>x<h>_<state>.png + build/shots/audit_report.json
// Run after: godot --headless --export-release Web build/web/index.html
import { chromium } from 'playwright';
import assert from 'assert';
import http from 'http'; import fs from 'fs'; import path from 'path';

const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web');
const sizes = [[800, 600], [1024, 600], [1280, 720], [1920, 1080], [844, 390]];
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.ogg': 'audio/ogg', '.mp3': 'audio/mpeg', '.json': 'application/json' };
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0]; const f = path.join(root, u === '/' ? 'index.html' : u);
  fs.readFile(f, (e, d) => { if (e) { r.writeHead(404); r.end(); return; } r.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream' }); r.end(d); });
});
await new Promise((res, rej) => { srv.once('error', rej); srv.listen(0, '127.0.0.1', res); });
const PORT = srv.address().port;
const sleep = ms => new Promise(r => setTimeout(r, ms));
const b = await chromium.launch({ executablePath: '/usr/bin/chromium', args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox'] });
fs.mkdirSync('build/shots', { recursive: true });
const report = { port: PORT, sizes: [], errors: [] };
const stateOf = p => p.evaluate(() => {
  const w = window.__hh?.world ?? {};
  return { map: w.map, day: w.day, minute: w.minute, coins: w.coins,
    dialog: w.dialog ? { speaker: w.dialog.speaker, text: (w.dialog.text || '').slice(0, 60), options: w.dialog.options, focus: w.dialog.focus,
      portrait: w.dialog.portrait, scrollable: !!w.dialog.scrollable, scroll_hint: !!w.dialog.scroll_hint,
      panel_rect: w.dialog.panel_rect ?? null } : null,
    board_open: !!w.board_open, board_focus: !!w.board_focus, sound_page: w.sound_page ?? null, credits_page: !!w.credits_page,
    sound_page_rect: w.sound_page_rect ?? null, hud_layout: w.hud_layout ?? null, captions_rect: w.captions_rect ?? null,
    ui_size: w.ui_size ?? null, requests_label: w.requests_label ?? null, toast: w.toast ?? null,
    title: w.title ?? null,
    prefs: w.prefs ?? null, text_size: w.text_size ?? null, ui_open: window.__hh?.ui_open ?? null };
});
const inside = (rect, ui, label, size) => {
  assert(Array.isArray(rect) && rect.length === 4, `${size}: ${label} rect missing (${JSON.stringify(rect)})`);
  assert(Array.isArray(ui) && ui.length === 2, `${size}: ui size missing`);
  const [x, y, w, h] = rect;
  assert(x >= -1 && y >= -1 && x + w <= ui[0] + 1 && y + h <= ui[1] + 1, `${size}: ${label} inside ${ui.join('x')} (${rect.map(v => v.toFixed(1)).join(',')})`);
};
const shot = (p, name) => p.screenshot({ path: `build/shots/audit_${name}.png` });
const waitDialog = (p, pred, label) => p.waitForFunction(src => {
  const d = window.__hh?.world?.dialog;
  return !!d && (new Function('d', 'return ' + src))(d);
}, pred, { timeout: 20000 }).catch(e => { throw new Error(`dialog ${label}: ${e.message}`); });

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
    await p.waitForFunction(() => window.__hh?.world?.title?.focus >= 0, null, { timeout: 20000 });
    await shot(p, `${size}_title`);
    entry.states.title = await stateOf(p);
    const title = entry.states.title.title;
    assert(title && title.focus >= 0, `${size}: title focus published`);
    assert(title.options[title.focus] === 'New Game' || title.options[title.focus] === 'Continue', `${size}: title starts on New Game/Continue (${title.options[title.focus]})`);
    for (let i = 0; i < title.options.length; i++) inside(title.rects[i], title.ui_size, `title ${title.options[i]}`, size);
    const importIdx = title.options.indexOf('Import Save File');
    assert(importIdx >= 0 && importIdx > title.options.indexOf('Sound and settings'), `${size}: Import is demoted below the secondary actions`);
    const importRect = title.rects[importIdx];
    const tcx = title.ui_size[0] / 2, tcy = title.ui_size[1] / 2;
    const centerIsImport = tcx >= importRect[0] && tcx <= importRect[0] + importRect[2] && tcy >= importRect[1] && tcy <= importRect[1] + importRect[3];
    assert(!centerIsImport, `${size}: Import button is clear of the visual centre (${importRect.map(v => v.toFixed(1)).join(',')})`);

    await p.keyboard.press('KeyE');
    await p.waitForFunction(() => window.__hh?.world?.map === 'lobby', null, { timeout: 60000 });
    await sleep(900);
    await shot(p, `${size}_dialog`);
    entry.states.dialog = await stateOf(p);
    inside(entry.states.dialog.dialog.panel_rect, entry.states.dialog.ui_size, 'intro panel', size);

    for (let i = 0; i < 3; i++) { await sleep(600); await p.keyboard.press('KeyE'); }
    await sleep(500);
    await shot(p, `${size}_hud`);
    entry.states.hud = await stateOf(p);
    assert(entry.states.hud.requests_label === 'Requests 0 (R)', `${size}: requests label shows key and count (${entry.states.hud.requests_label})`);
    const hl = entry.states.hud.hud_layout;
    inside(hl.prompt, entry.states.hud.ui_size, 'prompt', size);
    inside(hl.carry, entry.states.hud.ui_size, 'carry', size);
    assert(hl.prompt[0] + hl.prompt[2] <= hl.carry[0], `${size}: prompt cannot overlap carry (${hl.prompt[0]}+${hl.prompt[2]} <= ${hl.carry[0]})`);

    // Speakerless scrollable narration must show the scroll hint too.
    await p.evaluate(() => { window.__hh_cmd = 'say:|' + 'The long corridor keeps its own accounts of the night. '.repeat(60); });
    await waitDialog(p, "d.speaker === '' && d.scrollable && d.scroll_hint", 'speakerless scroll hint');
    entry.states.scroll = await stateOf(p);
    assert(entry.states.scroll.dialog.scroll_hint === true, `${size}: speakerless scroll hint visible`);
    inside(entry.states.scroll.dialog.panel_rect, entry.states.scroll.ui_size, 'scroll panel', size);
    await shot(p, `${size}_scroll`);
    await p.keyboard.press('KeyE');
    await p.waitForFunction(() => !window.__hh?.world?.dialog, null, { timeout: 10000 });
    await sleep(400);

    await p.keyboard.press('KeyJ'); await sleep(900);
    await waitDialog(p, "d.options?.includes('Close')", 'ledger');
    await shot(p, `${size}_ledger`);
    entry.states.ledger = await stateOf(p);
    assert(entry.states.ledger.dialog.scrollable && entry.states.ledger.dialog.scroll_hint, `${size}: ledger scroll hint visible`);
    inside(entry.states.ledger.dialog.panel_rect, entry.states.ledger.ui_size, 'ledger panel', size);

    await p.keyboard.press('Escape'); await sleep(400);   // ledger: cancel -> Close (last option)
    // Longest caption + the request board must not collide at the smallest window.
    await p.evaluate(() => { window.__hh_cmd = 'sfx:harbour_bell_high'; });
    await p.waitForFunction(() => (window.__hh?.world?.captions || []).some(t => t.includes('harbour bell strikes three times')), null, { timeout: 10000 });
    await p.keyboard.press('KeyR'); await sleep(600);
    await shot(p, `${size}_board`);
    entry.states.board = await stateOf(p);
    assert(entry.states.board.board_open === true, `${size}: request board opens`);
    const boardRect = entry.states.board.hud_layout.board;
    const capRect = entry.states.board.captions_rect;
    inside(boardRect, entry.states.board.ui_size, 'request board', size);
    inside(capRect, entry.states.board.ui_size, 'caption box', size);
    assert(capRect[0] + capRect[2] <= boardRect[0], `${size}: captions cannot overlap the request board (${capRect[0]}+${capRect[2]} <= ${boardRect[0]})`);

    await p.keyboard.press('Escape'); await sleep(400);   // board closed by cancel
    await p.keyboard.press('Escape'); await sleep(900);   // pause menu
    await waitDialog(p, "d.options?.includes('Resume')", 'pause menu');
    await shot(p, `${size}_menu`);
    entry.states.menu = await stateOf(p);
    const menu = entry.states.menu.dialog;
    inside(menu.panel_rect, entry.states.menu.ui_size, 'pause panel', size);
    assert(menu.options[menu.focus] === 'Resume', `${size}: pause default focus is Resume (${menu.options[menu.focus]})`);

    // Esc-Enter-Enter must resume, never save or quit to title.
    await p.keyboard.press('Enter'); await sleep(600);
    await p.waitForFunction(() => window.__hh?.ui_open === 0 && !window.__hh?.world?.dialog, null, { timeout: 10000 });
    await p.keyboard.press('Enter'); await sleep(500);
    const after = await stateOf(p);
    assert(after.map === 'lobby' && !after.dialog, `${size}: round trip stays in the game`);
    assert(after.toast !== 'Game saved.', `${size}: round trip never saves (${after.toast})`);

    await p.keyboard.press('Escape'); await sleep(800);   // pause again; Resume is focused
    await waitDialog(p, "d.options?.includes('Sound and settings')", 'pause menu reopened');
    // (panel rect already asserted on the first pause capture)
    for (let i = 0; i < 4; i++) { await p.keyboard.press('ArrowUp'); await sleep(160); }  // Resume -> Sound and settings
    const before = await stateOf(p);
    assert(before.dialog.options[before.dialog.focus] === 'Sound and settings', `${size}: settings reached by keyboard`);
    await p.keyboard.press('KeyE'); await sleep(800);
    await shot(p, `${size}_settings`);
    entry.states.settings = await stateOf(p);
    assert(entry.states.settings.sound_page === 'master', `${size}: settings page focused`);
    inside(entry.states.settings.sound_page_rect, entry.states.settings.ui_size, 'settings panel', size);

    // keyboard slider check: master volume down 5% via ArrowLeft
    const prefs0 = (await stateOf(p)).prefs;
    await p.keyboard.press('ArrowLeft'); await sleep(300);
    const prefs1 = (await stateOf(p)).prefs;
    entry.slider_check = { before: prefs0, after: prefs1 };
    assert(prefs0.master - prefs1.master >= 0.04, `${size}: master slider responds (${prefs0.master} -> ${prefs1.master})`);
  } catch (err) {
    entry.error = String(err).slice(0, 300);
    try { await shot(p, `${size}_FAIL`); } catch {}
  }
  report.sizes.push(entry);
  await ctx.close();
}
fs.writeFileSync('build/shots/audit_report.json', JSON.stringify(report, null, 1));
const bad = report.sizes.filter(e => e.error || (e.console_errors || []).length);
console.log(`ui audit: ${report.sizes.length} viewports, ${bad.length} failed${bad.length ? ': ' + bad.map(e => `${e.size} (${e.error || e.console_errors.join('; ')})`).join(' | ') : ''}`);
await b.close(); srv.close();
process.exit(bad.length ? 1 : 0);
