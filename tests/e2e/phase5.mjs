// Phase 5 E2E: Porter's Corridor (retreat, approach, reveal, both choices) and Vivienne's routes
// (friendship-only, dating, once-per-day talk, reload persistence, quest clues via the town).
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve('build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8097);
const browser = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const errs = [];
fs.mkdirSync('build/shots',{recursive:true});
let page;
const S = () => page.evaluate(() => window.__hh);
async function until(fn, what, ms=20000){ const t=Date.now(); for(;;){ const s=await S(); if(s && fn(s)) return s; if(Date.now()-t>ms) throw new Error('timeout: '+what+' '+JSON.stringify(s&&{map:s.world?.map,ui:s.ui_open,dlg:s.world?.dialog,cor:s.world?.cor})); await sleep(40);} }
const key = async (k, hold=60) => { await page.keyboard.down(k); await sleep(hold); await page.keyboard.up(k); };
async function moveAxis(axis, target){
  const [neg,pos] = axis==='x' ? ['KeyA','KeyD'] : ['KeyW','KeyS'];
  for(let i=0;i<500;i++){
    const s=await S(); const p=s.world.player[axis==='x'?0:1]; const d=target-p;
    if(Math.abs(d)<=(axis==='x'?1.5:3)) break;   // x is tight: 2 px off the shelf's spot catches the bench corner
    await page.keyboard.down(d>0?pos:neg); await sleep(Math.min(120, Math.max(20, Math.abs(d)/90*1000*0.6))); await page.keyboard.up(d>0?pos:neg); await sleep(25);
  }
}
async function goTo(id){
  const s=await S(); const prop=s.world.props.find(p=>p.id===id); assert(prop, 'no prop '+id+' on '+s.world.map+': '+s.world.props.map(p=>p.id));
  const [sx,sy]=prop.stand;
  await moveAxis('y', s.world.lane); await moveAxis('x', sx); await moveAxis('y', sy);
}
async function dialogs(prefs=[]){
  await sleep(150); const used=new Set();
  for(let guard=0; guard<60; guard++){
    const s=await S();
    if(!s.world.dialog || !s.world.dialog.options){ if(s.ui_open===0) return; await sleep(60); continue; }
    const opts=s.world.dialog.options; let idx=-1;
    for(const re of prefs){ if(used.has(re)) continue; idx=opts.findIndex(o=>re.test(o)); if(idx>=0){ used.add(re); break; } }
    if(idx<0) idx = opts.length===1 ? 0 : opts.length-1;
    let cur=s.world.dialog.focus;
    while(cur!==idx){ await key('KeyS'); cur=(cur+1)%opts.length; }
    await key('KeyE'); await sleep(220);
  }
  throw new Error('dialog loop did not end');
}
async function act(id, prefs=[]){ await goTo(id); await key('KeyE'); await dialogs(prefs); }
async function load(name){
  if(page) await page.close();
  page = await browser.newPage({ viewport:{width:1280,height:720} });
  page.on('console',m=>{ if(m.type()==='error') errs.push(m.text()); }); page.on('pageerror',e=>errs.push(String(e)));
  await page.goto('http://localhost:8097/?e2e=1'); await sleep(4000); await page.mouse.click(5,5);
  const save = fs.readFileSync(`build/saves/${name}.json`,'utf8');
  await page.evaluate(s=>{ window.__hh_cmd='load:'+s; }, save);
  await until(s=>s.world && s.world.map && s.cash!==undefined, 'loaded '+name, 60000);
  await sleep(600);
}
async function reload(){
  await page.reload(); await sleep(5000); await page.mouse.click(5,5); await sleep(300);
  await key('KeyE'); await until(s=>s.world && s.world.map, 'reloaded');
}
let s;
const warm = async () => { await dialogs([]); };
// ---------- A. Hall, ballroom restore, piano parts, hosting ----------
await load('p5_rich');
s = await until(x=>x.world.props && x.world.props.length>0,'props');
assert(s.world.props.find(p=>p.id==='door_hall'), 'hall door in lobby '+JSON.stringify({m:s.world.map,p:s.world.props.map(p=>p.id)}));
await act('door_hall'); s = await until(x=>x.world.map==='hall','hall'); await dialogs();
s = await S();
await act('door_ballroom', [/Restore/]);
s = await until(x=>x.wings && x.wings.ballroom && x.wings.ballroom.state==='restored','ballroom restored');
assert.equal(s.cash, 2600);
await act('door_ballroom'); await until(x=>x.world.map==='ballroom','in ballroom'); await dialogs();
await act('piano', [/strings/i]); s = await until(x=>x.wings.ballroom.parts.includes('strings'),'strings');
await act('piano', [/action/i]); s = await until(x=>x.wings.ballroom.parts.includes('action'),'action');
assert.equal(s.cash, 2600-60-80);
const cash0 = s.cash;
await act('host_stand'); s = await until(x=>x.cash>cash0,'hosted evening');
await act('host_stand'); s = await S(); assert.equal(s.cash, cash0+5, 'hosting only once a day');
fs.writeFileSync('build/shots/p5_ballroom.png', await page.screenshot());

// ---------- B. Vivienne: future talk, proposal ----------
await act('door_out'); await until(x=>x.world.map==='hall','back in hall');
await act('door_out'); await until(x=>x.world.map==='lobby','back in lobby');
await act('door_101'); await until(x=>x.world.map==='room_101','room 101');
await act('guest_room', [/future/i, /marry/i]);
s = await until(x=>x.relationships.vivienne.commit!=='' ,'commitment started', 30000);
assert(['proposal','engaged'].includes(s.relationships.vivienne.commit), 'commit state '+s.relationships.vivienne.commit);
await act('guest_room', [/question|rehearsing/i, /Ask her/i]);
s = await until(x=>x.relationships.vivienne.commit==='engaged','engaged', 30000);
await dialogs(); await sleep(6000);
await reload();
s = await S(); assert.equal(s.relationships.vivienne.commit, 'engaged', 'engagement survives reload');
assert.equal(s.wings.ballroom.state, 'restored');

// ---------- C. Other wings, staff, stars ----------
s = await S(); assert.equal(s.world.map, 'ballroom', 'proposal happens in the ballroom');
await dialogs();
console.log('DBG', JSON.stringify({p:s.world.player, flow:s.world.flow, d:s.world.dialog, props:s.world.props.map(p=>p.id+':'+p.stand.join(','))}));
fs.writeFileSync('build/shots/dbg.png', await page.screenshot());
await act('door_out'); await until(x=>x.world.map==='hall','hall');
for (const [door, wing, map] of [['door_library','library','library'],['door_kitchen','kitchen','kitchen'],['door_courtyard','courtyard','courtyard']]) {
  await act(door, [/Restore/]); await until(x=>x.wings[wing] && x.wings[wing].state==='restored', wing);
  await act(door); await until(x=>x.world.map===map, 'in '+map); await dialogs();
  await act('door_out'); await until(x=>x.world.map==='hall','hall again');
}
s = await S(); assert(s.stars_best >= 2, 'stars '+s.stars_best);
await act('door_kitchen'); await until(x=>x.world.map==='kitchen','kitchen');
await act('hettie', [/Hire/]); s = await until(x=>x.staff.housekeeper && x.staff.housekeeper.hired, 'housekeeper hired');
await act('door_out'); await until(x=>x.world.map==='hall','hall');
await act('door_courtyard'); await until(x=>x.world.map==='courtyard','courtyard');
await act('door_west', [/Restore/]); s = await until(x=>x.wings.west_wing && x.wings.west_wing.state==='restored','west wing');
await act('door_west'); await until(x=>x.world.map==='west','west'); await dialogs();
fs.writeFileSync('build/shots/p5_west.png', await page.screenshot());

// ---------- D. Endgame from a late-game save ----------
await load('p5_endgame');
await act('door_stair'); s = await until(x=>x.world.map==='undercroft' || x.endgame.stage==='open','basement open', 30000);
await dialogs();
s = await until(x=>x.world.map==='undercroft','in undercroft');
for (let n=1;n<=11;n++){ await act('lamp_'+n); await until(x=>x.endgame.lamps===n,'lamp '+n); }
await act('hollow', [/keep/i]); s = await until(x=>x.endgame.stage==='done','legacy chosen', 60000);
await dialogs(); s = await S();
assert(['keep','open','rest'].includes(s.endgame.legacy));
await reload(); s = await S(); assert.equal(s.endgame.stage,'done','legacy persists');
fs.writeFileSync('build/shots/p5_end.png', await page.screenshot());
assert.deepEqual(errs, [], 'console errors: '+errs.join('|'));
console.log('PHASE 5 E2E OK; coins', s.cash, 'day', s.day, 'legacy', s.endgame.legacy);
await browser.close(); process.exit(0);
