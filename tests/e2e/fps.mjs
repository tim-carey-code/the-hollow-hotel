// Measures first-load time and FPS in headless Chromium (software GL: a floor, not a real-GPU number).
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path';
const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});});
const port = await new Promise((resolve, reject) => { srv.once('error', reject); srv.listen(0, '127.0.0.1', () => resolve(srv.address().port)); });
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const args = process.argv.includes('--gpu') ? [] : ['--use-gl=swiftshader','--enable-unsafe-swiftshader'];
const b = await chromium.launch({ executablePath:'/usr/bin/chromium', args:[...args,'--no-sandbox'] });
const p = await b.newPage({ viewport:{width:1280,height:720} });
let bytes=0; p.on('response', async r=>{ try{ bytes += (await r.body()).length; }catch{} });
const t0=Date.now(); await p.goto(`http://127.0.0.1:${port}/?e2e=1`);
await p.waitForFunction(()=>window.__hh===undefined||true); await sleep(4000);
await p.mouse.click(5,5); await p.keyboard.press('KeyE');
await p.waitForFunction(()=>window.__hh && window.__hh.world && window.__hh.world.map==='lobby', null, {timeout:60000});
console.log('first load to lobby ms', Date.now()-t0, 'transferred bytes', bytes);
await sleep(1500); const f=[];
for(let i=0;i<8;i++){ await p.keyboard.down(i%2?'KeyD':'KeyA'); await sleep(500); await p.keyboard.up(i%2?'KeyD':'KeyA'); f.push((await p.evaluate(()=>window.__hh.fps))); }
console.log('fps samples', f.join(','), 'avg', (f.reduce((a,c)=>a+c,0)/f.length).toFixed(1));
console.log('gpu renderer', await p.evaluate(()=>{const c=document.createElement('canvas').getContext('webgl2');const e=c&&c.getExtension('WEBGL_debug_renderer_info');return e?c.getParameter(e.UNMASKED_RENDERER_WEBGL):'n/a';}));
await b.close(); srv.close();
