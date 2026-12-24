// Opens a dialogue and the ledger at the five audit window sizes and checks the panel stays inside the canvas.
// Then loads a prepared save with two open requests and opens the request board (R) at the same sizes.
// The content fill / letterbox policy is checked from the audit screenshots by tools/audit_pixels.py.
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png','.ogg':'audio/ogg','.mp3':'audio/mpeg','.json':'application/json' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});});
const port = await new Promise((resolve, reject) => { srv.once('error', reject); srv.listen(0, '127.0.0.1', () => resolve(srv.address().port)); });
const URL0 = `http://127.0.0.1:${port}/?e2e=1`;
const sizes = [[800,600],[1024,600],[1280,720],[1920,1080],[844,390]];
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const b = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
fs.mkdirSync('build/shots',{recursive:true});
const inside = (rect, ui, label, size) => {
  assert(Array.isArray(rect) && rect.length === 4, `${size}: ${label} rect missing`);
  const [x, y, w, h] = rect;
  assert(x >= -1 && y >= -1 && x + w <= ui[0] + 1 && y + h <= ui[1] + 1, `${size}: ${label} inside ${ui.join('x')} (${rect.map(v => v.toFixed(1)).join(',')})`);
};
const watch = (p, errors) => { p.on('pageerror', e => errors.push(String(e))); p.on('console', m => { if (m.type() === 'error') errors.push(m.text()); }); };

// Fresh game: ledger at every size.
for (const [w,h] of sizes) {
  const ctx = await b.newContext({ viewport:{width:w,height:h} });
  const p = await ctx.newPage(); const errors = []; watch(p, errors);
  await p.goto(URL0); await sleep(4500);
  await p.mouse.click(5,5); await p.keyboard.press('KeyE');
  await p.waitForFunction(()=>window.__hh?.world?.map==='lobby', null, {timeout:60000});
  for (let i=0;i<3;i++){ await sleep(600); await p.keyboard.press('KeyE'); }      // dismiss intro
  await p.waitForFunction(()=>window.__hh?.ui_open===0 && !window.__hh?.world?.dialog, null, {timeout:10000});
  await sleep(300); await p.keyboard.press('KeyJ');
  await p.waitForFunction(()=>window.__hh?.world?.dialog?.panel_rect, null, {timeout:10000});
  const st = await p.evaluate(()=>window.__hh);
  assert(st.world.dialog && st.world.dialog.text.includes('Day 1'), `ledger open at ${w}x${h}`);
  inside(st.world.dialog.panel_rect, st.world.ui_size, 'ledger panel', `${w}x${h}`);
  assert.strictEqual(errors.length, 0, `console clean at ${w}x${h}: ${errors.join('; ')}`);
  await p.screenshot({path:`build/shots/resp_${w}x${h}.png`});
  await ctx.close();
}
console.log('responsive ledger checks passed at ' + sizes.map(s => s.join('x')).join(', '));

// The request board at every size, from a prepared save with two open requests.
const savePath = 'build/saves/p6d_ivy_visit1.json';
assert(fs.existsSync(savePath), `${savePath} missing; generate with tests/make_save.gd -- p6d_ivy_visit1 ${savePath}`);
const boardSave = fs.readFileSync(savePath, 'utf8');
for (const [w,h] of sizes) {
  const ctx = await b.newContext({ viewport:{width:w,height:h} });
  const p = await ctx.newPage(); const errors = []; watch(p, errors);
  await p.goto(URL0); await sleep(4000);
  await p.mouse.click(5,5);
  await p.evaluate(s => { window.__hh_cmd = 'load:' + s; }, boardSave);
  await p.waitForFunction(()=>window.__hh?.world?.map==='lobby', null, {timeout:60000});
  await p.waitForFunction(()=>window.__hh?.ui_open===0, null, {timeout:10000});
  await sleep(400);
  await p.keyboard.press('KeyR');
  await p.waitForFunction(()=>window.__hh?.board_open === true, null, {timeout:10000});
  const st = await p.evaluate(()=>window.__hh);
  assert(st.board_open === true && st.requests.length === 2, `board open with 2 rows at ${w}x${h} (open=${st.board_open}, rows=${st.requests?.length})`);
  inside(st.world.hud_layout.board, st.world.ui_size, 'request board', `${w}x${h}`);
  assert.strictEqual(errors.length, 0, `console clean (board) at ${w}x${h}: ${errors.join('; ')}`);
  await p.screenshot({path:`build/shots/resp_board_${w}x${h}.png`});
  await p.keyboard.press('KeyR');
  await p.waitForFunction(()=>window.__hh?.board_open === false, null, {timeout:10000});
  await ctx.close();
}
console.log('responsive request-board checks passed at ' + sizes.map(s => s.join('x')).join(', '));
await b.close(); srv.close();
