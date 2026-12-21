// Exterior style board gate (docs/PHASE6_PLAN.md section 3.8): bg_harbour in game with the ferry in,
// Nell at her stall and the drawn cast, at 1x (640x360) and 2x (1280x720), plus a night view.
// Screenshots only, no assertions beyond "the scene is there". Run after a web export.
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve('build/web');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8097);
const sleep = ms => new Promise(r=>setTimeout(r,ms));
fs.mkdirSync('build/shots/gate', { recursive: true });
const b = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });

function save(mods) {
  const d = JSON.parse(fs.readFileSync('tests/fixtures/save_v4_morning.json', 'utf8'));
  d.version = 5; d.satchel = {}; d.shore = { day: 0, taken: [], bottles_read: [] };
  d.arrival.luggage = ''; d.arrival2.luggage = '';
  d.flags = { ...d.flags, seen_harbour: true, seen_seafront: true, nell_met: true };
  return JSON.stringify(Object.assign(d, mods));
}
async function shot(name, w, h, mods, want) {
  const p = await b.newPage({ viewport: { width: w, height: h } });
  const errors = []; p.on('pageerror', e => errors.push(String(e)));
  await p.goto('http://localhost:8097/?e2e=1'); await sleep(4000); await p.mouse.click(w / 2, h / 2);
  await p.evaluate(s => { window.__hh_cmd = 'load:' + s; }, save(mods));
  await p.waitForFunction(m => window.__hh?.world?.map === m, mods.location.map, { timeout: 60000 });
  await sleep(1500);
  const s = await p.evaluate(() => window.__hh);
  const ids = s.world.props.map(q => q.id);
  for (const id of want) assert(ids.includes(id), name + ': expected ' + id + ' in ' + ids.join(','));
  await p.screenshot({ path: `build/shots/gate/${name}.png` });
  assert.deepEqual(errors, []);
  await p.close();
  console.log(name, 'min', s.minute, 'props', ids.join(','));
}
const day = { day: 2, minute: 800, location: { map: 'harbour', x: 300, y: 150 }, fired_today: ['shop_open', 'boat'] };
await shot('harbour_2x', 1280, 720, day, ['ferry', 'stall', 'nell']);
await shot('harbour_1x', 640, 360, day, ['ferry', 'stall', 'nell']);
await shot('harbour_night_2x', 1280, 720, { ...day, minute: 1290, fired_today: ['shop_open', 'boat', 'arrivals', 'evening', 'shop_close'] }, ['stall']);
const at = (map, minute, x, y) => ({ ...day, minute, location: { map, x, y } });
for (const [n, m] of [['a', 540], ['b', 860]]) await shot('shore_' + n + '_2x', 1280, 720, { ...at('seafront', m, 320, 180), fired_today: m > 780 ? ['shop_open', 'boat'] : ['shop_open'] }, []);
await shot('town_2x', 1280, 720, at('town', 800, 320, 200), []);
// Day 11: low water about 21:20, so the cave mouth shows.
await shot('shore_cave_2x', 1280, 720, { ...at('seafront', 1290, 320, 180), day: 11, fired_today: ['shop_open', 'boat', 'arrivals', 'evening', 'shop_close'] }, ['cave']);
await b.close(); srv.close();
console.log('gate shots: build/shots/gate/');
