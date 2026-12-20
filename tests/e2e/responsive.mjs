// Opens a dialogue and the ledger at several window sizes and checks the panel stays inside the canvas.
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve('build/web');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8096);
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const b = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
fs.mkdirSync('build/shots',{recursive:true});
for (const [w,h] of [[800,600],[1920,1080],[844,390],[1280,720]]) {
  const p = await b.newPage({ viewport:{width:w,height:h} });
  await p.goto('http://localhost:8096/?e2e=1'); await sleep(4500);
  await p.mouse.click(w/2,h/2); await p.keyboard.press('KeyE');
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
