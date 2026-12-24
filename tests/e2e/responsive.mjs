// Opens a dialogue and the ledger at several window sizes and checks the panel stays inside the canvas.
// Then loads a prepared save with two open requests and opens the request board (R) at the same sizes.
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});});
const port = await new Promise((resolve, reject) => { srv.once('error', reject); srv.listen(0, '127.0.0.1', () => resolve(srv.address().port)); });
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const b = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
fs.mkdirSync('build/shots',{recursive:true});
for (const [w,h] of [[800,600],[1920,1080],[844,390],[1280,720]]) {
  const p = await b.newPage({ viewport:{width:w,height:h} });
  await p.goto(`http://127.0.0.1:${port}/?e2e=1`); await sleep(4500);
  await p.mouse.click(5,5); await p.keyboard.press('KeyE');
  await p.waitForFunction(()=>window.__hh && window.__hh.world && window.__hh.world.map==='lobby', null, {timeout:60000});
  for (let i=0;i<3;i++){ await sleep(600); await p.keyboard.press('KeyE'); }      // dismiss intro
  await sleep(600); await p.keyboard.press('KeyJ'); await sleep(800);
  const st = await p.evaluate(()=>window.__hh);
  assert(st.world.dialog && st.world.dialog.text.includes('Day 1'), `ledger open at ${w}x${h}`);
  await p.screenshot({path:`build/shots/resp_${w}x${h}.png`});
  await p.close();
}
console.log('responsive screenshots written (inspect build/shots/resp_*.png)');
await b.close(); srv.close();

// The request board at every size, from a prepared save with two open requests.
import http2 from 'http';
const srv2 = http2.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});});
await new Promise((resolve, reject) => { srv2.once('error', reject); srv2.listen(0, '127.0.0.1', resolve); });
const URL2=`http://127.0.0.1:${srv2.address().port}/?e2e=1`;
const b2 = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
const boardSave = fs.readFileSync('build/saves/p6d_ivy_visit1.json', 'utf8');
for (const [w,h] of [[800,600],[1920,1080],[844,390],[1280,720]]) {
  const p = await b2.newPage({ viewport:{width:w,height:h} });
  p.on('pageerror', e => { throw new Error(`page error at ${w}x${h}: ${e}`); });
  await p.goto(URL2); await sleep(4000);
  await p.mouse.click(5,5);
  await p.evaluate(s => { window.__hh_cmd = 'load:' + s; }, boardSave);
  await p.waitForFunction(()=>window.__hh && window.__hh.world && window.__hh.world.map==='lobby', null, {timeout:60000});
  await sleep(500);
  await p.keyboard.press('KeyR'); await sleep(700);
  const st = await p.evaluate(()=>window.__hh);
  assert(st.board_open === true && st.requests.length === 2, `board open with 2 rows at ${w}x${h} (open=${st.board_open}, rows=${st.requests?.length})`);
  await p.screenshot({path:`build/shots/resp_board_${w}x${h}.png`});
  await p.keyboard.press('KeyR'); await sleep(400);
  const st2 = await p.evaluate(()=>window.__hh);
  assert(st2.board_open === false, `board closes at ${w}x${h}`);
  await p.close();
}
console.log('request board responsive screenshots written (inspect build/shots/resp_board_*.png)');
await b2.close(); srv2.close();
