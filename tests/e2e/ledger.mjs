// Worst-case ledger (many stays, clues, relics): must stay on screen, scroll, and close.
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve('build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8093);
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const save = fs.readFileSync('build/saves/ledger.json','utf8');
const b = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
fs.mkdirSync('build/shots',{recursive:true});
for (const [w,h] of [[1280,720],[844,390]]) {
  const p = await b.newPage({ viewport:{width:w,height:h} });
  await p.goto('http://localhost:8093/?e2e=1'); await sleep(4000); await p.mouse.click(5,5);
  await p.evaluate(s=>{ window.__hh_cmd='load:'+s; }, save);
  await p.waitForFunction(()=>window.__hh && window.__hh.world && window.__hh.world.map==='lobby', null, {timeout:60000});
  await sleep(600); await p.keyboard.press('KeyJ'); await sleep(900);
  let st = await p.evaluate(()=>window.__hh);
  assert(st.world.dialog && st.world.dialog.text.includes('GUESTS'), 'ledger open');
  assert.equal(st.world.dialog.scrollable, true, 'long ledger is scrollable');
  await p.screenshot({path:`build/shots/ledger_${w}_top.png`});
  for (let i=0;i<6;i++){ await p.keyboard.press('KeyS'); await sleep(120); }
  await p.screenshot({path:`build/shots/ledger_${w}_scrolled.png`});
  assert.equal(await p.evaluate(()=>window.__hh.minute), st.minute, 'scrolling the ledger does not run the clock');
  await p.keyboard.press('KeyE'); await sleep(500);
  st = await p.evaluate(()=>window.__hh); assert(!st.world.dialog, 'ledger closes with E');
  await p.close();
}
console.log('LEDGER OK'); await b.close(); srv.close();
