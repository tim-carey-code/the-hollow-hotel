// Fast repro of the Room 103 mirror beat: loads a prepared night-2 save and runs it N times.
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve('build/web');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8095);
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const save = fs.readFileSync('build/saves/night2.json','utf8');
const b = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
const runs = Number(process.argv[2] || 3);
for (let n=0;n<runs;n++){
  const p = await b.newPage({ viewport:{width:1280,height:720} });
  const logs=[]; p.on('console',m=>logs.push(m.type()+': '+m.text())); p.on('pageerror',e=>logs.push('PAGEERROR '+e));
  await p.goto('http://localhost:8095/?e2e=1'); await sleep(4000); await p.mouse.click(640,360);
  await p.evaluate(s=>{ window.__hh_cmd = 'load:'+s; }, save);
  await p.waitForFunction(()=>window.__hh && window.__hh.world && window.__hh.world.map==='room_103' && window.__hh.phase===3, null, {timeout:60000});
  await sleep(500);
  const S = () => p.evaluate(()=>window.__hh);
  await p.keyboard.press('KeyE');                        // at the mirror
  for (let i=0;i<12;i++){
    await sleep(400); const s = await S();
    if (s.world.map==='memory_103') break;
    const d = s.world.dialog;
    if (d) { console.log(`run ${n} step ${i}: "${d.text.slice(0,40)}" opts=${d.options.length} focus=${d.focus} ui_open=${s.ui_open}`);
             if (d.options.length>1) { const idx = d.options.findIndex(o=>/Turn around/.test(o)); for (let k=0;k<idx;k++) await p.keyboard.press('KeyS'); }
             await p.keyboard.press('KeyE'); }
  }
  const s = await S(); console.log(`run ${n}: map=${s.world.map} memory=${s.memory_stage} ui_open=${s.ui_open}`);
  assert.equal(s.world.map, 'memory_103', 'the mirror opens the memory');
  assert.equal(s.memory_stage, 'active');
  await sleep(2300);
  assert.equal((await S()).minute, s.minute, 'the clock stops throughout the memory set piece');
  if (logs.some(l=>/error/i.test(l))) console.log(logs.filter(l=>/error/i.test(l)).slice(0,5).join('\n'));
  await p.screenshot({path:`build/shots/haunt_${n}.png`});
  await p.close();
}
await b.close(); srv.close();
