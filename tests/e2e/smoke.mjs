import { chromium, firefox, webkit } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path';
const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png','.pck':'application/octet-stream' };
const srv = http.createServer((q,r)=>{ const f=path.join(root,q.url==='/'?'index.html':q.url.split('?')[0]);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});});
const port = await new Promise((resolve, reject) => { srv.once('error', reject); srv.listen(0, '127.0.0.1', () => resolve(srv.address().port)); });
const kind = process.env.HH_BROWSER || 'chromium';
const engine = { chromium, firefox, webkit }[kind] || chromium;
const launch = kind === 'chromium'
  ? { executablePath: process.env.CHROMIUM_PATH || chromium.executablePath(), args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] }
  : {};
console.log('browser:', kind);
const b = await engine.launch(launch);
const p = await b.newPage({ viewport:{width:1280,height:720} });
const errs=[]; p.on('console',m=>{ if(m.type()==='error') errs.push(m.text()); }); p.on('pageerror',e=>errs.push(String(e)));
const t0=Date.now(); await p.goto(`http://127.0.0.1:${port}/`); await p.waitForTimeout(6000);
console.log('load+boot ms', Date.now()-t0);
await p.screenshot({path:'build/shot0.png'});
await p.keyboard.down('KeyD'); await p.waitForTimeout(800); await p.keyboard.up('KeyD');
await p.screenshot({path:'build/shot1.png'});
console.log('errors:', errs); await b.close(); srv.close();
process.exit(errs.length?1:0);
