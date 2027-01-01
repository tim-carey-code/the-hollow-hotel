// Load every committed real save fixture (v1 through v5) in the browser export.
// Each one must migrate on import, reach the hotel map without console errors,
// and report the current save version.
import { chromium, firefox, webkit } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';

const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png','.pck':'application/octet-stream' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8103);
const kind = process.env.HH_BROWSER || 'chromium';
const engine = { chromium, firefox, webkit }[kind] || chromium;
const launch = kind === 'chromium'
  ? { executablePath: process.env.CHROMIUM_PATH || '/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] }
  : {};
const b = await engine.launch(launch);
const p = await b.newPage({ viewport:{width:1280,height:720} });
const errors=[]; p.on('console',m=>{ if(m.type()==='error') errors.push(m.text()); }); p.on('pageerror',e=>errors.push(String(e)));
const sleep = ms => new Promise(r=>setTimeout(r,ms));
await p.goto('http://localhost:8103/?e2e=1');
await p.waitForFunction(()=>window.__hh?.world?.prefs, null, {timeout:60000});
await sleep(500);
const files = fs.readdirSync('tests/fixtures').filter(f=>/^save_v[1-5]_.*\.json$/.test(f)).sort();
assert.ok(files.length >= 20, 'expected the full fixture set');
for (const f of files) {
  const text = fs.readFileSync(path.join('tests/fixtures', f), 'utf8');
  const raw = JSON.parse(text);
  await p.evaluate(t => { window.__hh = null; window.__hh_cmd = 'load:' + t; }, text);
  await p.waitForFunction(day => window.__hh?.world?.map && window.__hh.version === 6 && window.__hh.day === day,
    raw.day ?? 1, {timeout:30000});
  const s = await p.evaluate(() => window.__hh);
  assert.equal(s.version, 6, f + ' migrated to v6');
  assert.equal(s.day, raw.day ?? s.day, f + ' keeps its day');
  console.log('ok', f, 'v' + (raw.version ?? '?') + ' -> v6');
  await sleep(80);
}
assert.deepStrictEqual(errors, [], 'no console errors during migration loads');
console.log(`migrations: ${files.length} fixtures loaded (${kind})`);
await b.close(); srv.close();
