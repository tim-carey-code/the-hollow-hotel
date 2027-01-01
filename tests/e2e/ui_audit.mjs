// UI/UX audit: drives one fresh first-run per viewport through
// title → intro dialog → HUD → speakerless scroll text → ledger → request board → pause menu → settings,
// screenshotting each state and asserting focus, hints, feedback and console health.
// Output: build/shots/audit_<w>x<h>_<state>.png + build/shots/audit_report.json
// Run after: godot --headless --export-release Web build/web-test/index.html
import { chromium } from 'playwright';
import assert from 'assert';
import http from 'http'; import fs from 'fs'; import path from 'path';

const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web-test');
const sizes = [[800, 600], [1024, 600], [1280, 720], [1920, 1080], [844, 390]];
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.ogg': 'audio/ogg', '.mp3': 'audio/mpeg', '.json': 'application/json' };
const srv = http.createServer((q, r) => {
  let pathname;
  try { pathname = new URL(q.url, 'http://127.0.0.1').pathname; } catch { r.writeHead(400); r.end(); return; }
  const f = path.resolve(root, pathname === '/' ? 'index.html' : '.' + pathname);
  if (f !== root && !f.startsWith(root + path.sep)) { r.writeHead(404); r.end(); return; }
  fs.readFile(f, (e, d) => { if (e) { r.writeHead(404); r.end(); return; } r.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream' }); r.end(d); });
});
await new Promise((res, rej) => { srv.once('error', rej); srv.listen(0, '127.0.0.1', res); });
const PORT = srv.address().port;
const sleep = ms => new Promise(r => setTimeout(r, ms));
const b = await chromium.launch({ executablePath: '/usr/bin/chromium', args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox'] });
fs.mkdirSync('build/shots', { recursive: true });
// Start from an empty evidence set so a failed run can never be padded by previous captures.
for (const name of fs.readdirSync('build/shots')) {
  if (/^audit_.*\.png$/.test(name) || name === 'audit_report.json') fs.rmSync(path.join('build/shots', name), { force: true });
}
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
    prefs: w.prefs ?? null, text_size: w.text_size ?? null, ui_open: window.__hh?.ui_open ?? null,
    save_count: window.__hh?.save_count ?? null };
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
    // The label follows the last input device ((R) keyboard, (L1) gamepad): a pad
    // touched mid-run would legitimately flip it, so accept either binding.
    assert(/^Requests 0 \((?:R|L1)\)$/.test(entry.states.hud.requests_label), `${size}: requests label shows binding and count (${entry.states.hud.requests_label})`);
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
    const saveBase = (await stateOf(p)).save_count;
    await p.keyboard.press('Escape'); await sleep(900);   // pause menu
    await waitDialog(p, "d.options?.includes('Resume')", 'pause menu');
    await shot(p, `${size}_menu`);
    entry.states.menu = await stateOf(p);
    const menu = entry.states.menu.dialog;
    inside(menu.panel_rect, entry.states.menu.ui_size, 'pause panel', size);
    assert(menu.options[menu.focus] === 'Resume', `${size}: pause default focus is Resume (${menu.options[menu.focus]})`);

    // Clicking the HUD Requests button while the menu is open must not steal focus or queue the board.
    const req = entry.states.menu.hud_layout.requests;
    const sc = Math.min(w / 640, h / 360), ox = (w - 640 * sc) / 2, oy = (h - 360 * sc) / 2;
    await p.mouse.click(ox + (req[0] + req[2] / 2) * sc, oy + (req[1] + req[3] / 2) * sc);
    await sleep(400);
    const clicked = await stateOf(p);
    assert(clicked.board_open === false && clicked.board_focus === false, `${size}: Requests click during pause does not open or focus the board`);
    assert(clicked.dialog && clicked.dialog.options[clicked.dialog.focus] === 'Resume', `${size}: Requests click during pause keeps Resume focused`);

    // Esc-Enter-Enter must resume, never save or quit to title, and never rewrite the save.
    await p.keyboard.press('Enter'); await sleep(600);
    await p.waitForFunction(() => window.__hh?.ui_open === 0 && !window.__hh?.world?.dialog, null, { timeout: 10000 });
    await p.keyboard.press('Enter'); await sleep(500);
    const after = await stateOf(p);
    assert(after.map === 'lobby' && !after.dialog, `${size}: round trip stays in the game`);
    assert(after.toast !== 'Game saved.', `${size}: round trip never saves (${after.toast})`);
    assert(after.save_count === saveBase, `${size}: closing the pause menu leaves the save untouched (${saveBase} -> ${after.save_count})`);
    assert(after.board_open === false, `${size}: no request board pops open after the pause menu`);

    // Changing clock speed persists immediately; resuming without a change does not write again.
    await p.keyboard.press('Escape'); await sleep(800);
    await waitDialog(p, "d.options?.includes('Clock speed: Normal')", 'pause menu for clock speed');
    const saveBeforeClock = (await stateOf(p)).save_count;
    for (let i = 0; i < 3; i++) { await p.keyboard.press('ArrowUp'); await sleep(160); }  // Resume -> Clock speed
    let clockState = await stateOf(p);
    assert(clockState.dialog.options[clockState.dialog.focus] === 'Clock speed: Normal', `${size}: clock speed reached by keyboard`);
    await p.keyboard.press('KeyE'); await sleep(500);
    await waitDialog(p, "d.options?.includes('Clock speed: Relaxed')", 'clock speed toggled');
    clockState = await stateOf(p);
    assert(clockState.save_count === saveBeforeClock + 1, `${size}: clock speed change writes the save immediately (${saveBeforeClock} -> ${clockState.save_count})`);
    assert(clockState.dialog.options[clockState.dialog.focus] === 'Resume', `${size}: pause menu reopens on Resume after clock change`);
    await p.keyboard.press('KeyE'); await sleep(600);
    await p.waitForFunction(() => window.__hh?.ui_open === 0 && !window.__hh?.world?.dialog, null, { timeout: 10000 });
    await sleep(400);
    const afterClock = await stateOf(p);
    assert(afterClock.map === 'lobby' && !afterClock.dialog, `${size}: resuming after clock change stays in the game`);
    assert(afterClock.save_count === saveBeforeClock + 1, `${size}: unchanged Resume adds no write (${saveBeforeClock} -> ${afterClock.save_count})`);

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

    // Quit to title: Cancel returns to the pause menu without saving.
    await p.keyboard.press('Escape'); await sleep(700);
    await waitDialog(p, "d.options?.includes('Resume')", 'pause menu after settings');
    let q = await stateOf(p);
    assert(q.dialog.options[q.dialog.focus] === 'Resume', `${size}: pause menu returns focused on Resume after settings`);
    const saveBeforeQuit = q.save_count;
    await p.keyboard.press('ArrowUp'); await sleep(300);
    q = await stateOf(p);
    assert(q.dialog.options[q.dialog.focus] === 'Quit to title', `${size}: Quit to title reached by keyboard (${q.dialog.options[q.dialog.focus]})`);
    await p.keyboard.press('KeyE'); await sleep(500);
    await waitDialog(p, "d.options?.includes('Save and quit') && d.options?.includes('Cancel')", 'quit confirmation');
    q = await stateOf(p);
    assert(q.dialog.options[q.dialog.focus] === 'Cancel', `${size}: quit confirmation defaults to Cancel (${q.dialog.options[q.dialog.focus]})`);
    await p.keyboard.press('Escape'); await sleep(700);
    await waitDialog(p, "d.options?.includes('Resume')", 'pause menu after cancelling quit');
    q = await stateOf(p);
    assert(q.dialog.options[q.dialog.focus] === 'Resume', `${size}: cancelling quit returns to the pause menu`);
    assert(q.map === 'lobby' && q.save_count === saveBeforeQuit, `${size}: cancelling quit stays in the game without saving`);

    // A failed save keeps the player in-game and reports the failure instead of leaving.
    await p.evaluate(() => { window.__hh_cmd = 'block_saves:1'; });
    await p.waitForFunction(() => window.__hh?.saves_blocked === true, null, { timeout: 5000 });
    await p.keyboard.press('ArrowUp'); await sleep(300);
    q = await stateOf(p);
    assert(q.dialog.options[q.dialog.focus] === 'Quit to title', `${size}: Quit to title reached for blocked save (${q.dialog.options[q.dialog.focus]})`);
    await p.keyboard.press('KeyE'); await sleep(500);
    await waitDialog(p, "d.options?.includes('Save and quit')", 'quit confirmation for blocked save');
    await p.keyboard.press('ArrowUp'); await sleep(300);
    q = await stateOf(p);
    assert(q.dialog.options[q.dialog.focus] === 'Save and quit', `${size}: blocked save quit selected`);
    await p.keyboard.press('KeyE'); await sleep(600);
    await waitDialog(p, "d.options?.includes('Resume')", 'pause menu after blocked save quit');
    q = await stateOf(p);
    assert(q.map === 'lobby' && !q.title, `${size}: failed save quit stays in the game`);
    assert(q.save_count === saveBeforeQuit, `${size}: failed save quit counts no write (${saveBeforeQuit} -> ${q.save_count})`);
    assert(/Could not save/.test(q.toast || ''), `${size}: failed save quit reports the failure (${q.toast})`);
    await p.evaluate(() => { window.__hh_cmd = 'block_saves:0'; });
    await p.waitForFunction(() => window.__hh?.saves_blocked === false, null, { timeout: 5000 });

    // Save and quit: writes the save and lands on the title with Continue present.
    await p.keyboard.press('ArrowUp'); await sleep(300);
    q = await stateOf(p);
    assert(q.dialog.options[q.dialog.focus] === 'Quit to title', `${size}: Quit to title reached again`);
    await p.keyboard.press('KeyE'); await sleep(500);
    await waitDialog(p, "d.options?.includes('Save and quit')", 'quit confirmation again');
    await p.keyboard.press('ArrowUp'); await sleep(300);
    q = await stateOf(p);
    assert(q.dialog.options[q.dialog.focus] === 'Save and quit', `${size}: intent to save and quit selected`);
    await p.keyboard.press('KeyE');
    await p.waitForFunction(() => {
      const t = window.__hh?.world?.title;
      return t && t.focus >= 0 && (t.options || []).includes('Continue');
    }, null, { timeout: 20000 });
    await sleep(400);
    const savedTitle = await stateOf(p);
    entry.quit_to_title = savedTitle.title;
    assert(savedTitle.title.options[savedTitle.title.focus] === 'Continue', `${size}: saved game returns to Continue on the title`);
    assert(savedTitle.save_count >= saveBeforeQuit + 1, `${size}: Save and quit writes the save (${saveBeforeQuit} -> ${savedTitle.save_count})`);
    const titleCy = savedTitle.ui_size[1] / 2;
    assert(!savedTitle.title.rects.some(r => titleCy >= r[1] && titleCy <= r[1] + r[3]), `${size}: saved-game title has no button on the vertical centre`);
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
