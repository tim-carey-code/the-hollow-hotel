// Phase 4 E2E: Porter's Corridor (retreat, approach, reveal, both choices) and Vivienne's routes
// (friendship-only, dating, once-per-day talk, reload persistence, quest clues via the town).
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve('build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8094);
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
  await page.goto('http://localhost:8094/?e2e=1'); await sleep(4000); await page.mouse.click(5,5);
  const save = fs.readFileSync(`build/saves/${name}.json`,'utf8');
  await page.evaluate(s=>{ window.__hh_cmd='load:'+s; }, save);
  await until(s=>s.world && s.world.map && s.cash!==undefined, 'loaded '+name, 60000);
  await sleep(600);
}
async function reload(){
  await sleep(1500);   // the web save reaches IndexedDB asynchronously; let it sync first
  await page.reload(); await sleep(5000); await page.mouse.click(5,5); await sleep(300);
  await key('KeyE'); await until(s=>s.world && s.world.map, 'reloaded');
}
let s, v;
const viv = async () => (await S()).relationships.vivienne;

if(!process.env.ONLY4){
// ---------- 1. Porter's Corridor ----------
await load('porter');
s = await S();
assert.equal(s.hauntings.porter.tonight, true, 'cupboard is lit tonight');
assert(s.world.props.find(p=>p.id==='cupboard'));
await act('cupboard');
s = await until(x=>x.world.map==='corridor','entered corridor');
assert.equal(s.hauntings.porter.stage,'active');
await sleep(500);
// Stand still: the silhouette gains ground, but the hotel clock is paused.
const corridorStart = await S();
let a = corridorStart.world.cor.sil[0]; await sleep(3500); s = await S(); let b = s.world.cor.sil[0];
assert(b < a - 20, `silhouette approaches while still (${a} -> ${b})`);
assert.equal(s.minute, corridorStart.minute, 'the corridor set piece holds the clock');
// move: lamps ahead go out, silhouette stops gaining
await page.keyboard.down('KeyD'); await sleep(1800); await page.keyboard.up('KeyD');
s = await S(); assert(s.world.cor.out >= 1, 'a lamp has gone out'); 
await page.screenshot({path:'build/shots/corridor_dark.png'});
await page.keyboard.down('KeyD'); await sleep(250); const c1 = (await S()).world.cor.sil[0]; await sleep(600); const c2 = (await S()).world.cor.sil[0]; await page.keyboard.up('KeyD');
assert(Math.abs(c2 - c1) < 1.5, `silhouette does not close in while the player moves (${c1} -> ${c2})`);
// retreat is always possible
await act('door_out');
s = await until(x=>x.world.map==='lobby','retreated to lobby');
assert.equal(s.hauntings.porter.stage,'active','retreating costs nothing and keeps the haunting open');
// go back in and finish: walk right until Ambrose appears
await act('cupboard'); await until(x=>x.world.map==='corridor','re-entered');
await moveAxis('y', 130);
await page.keyboard.down('KeyD');
await until(x=>x.world.dialog, 'Ambrose appears', 40000);
await page.keyboard.up('KeyD');
await page.screenshot({path:'build/shots/corridor_reveal.png'});
await dialogs([/Stay on/]);
s = await until(x=>x.world.map==='lobby' && x.hauntings.porter.stage==='resolved','resolved, back in the lobby');
assert.equal(s.hauntings.porter.choice,'stay'); assert(s.clues.includes('clue_porter')); assert(s.clues.includes('clue_cellar_orders'));
const n1 = s.clues.length;
await reload();
s = await S(); assert.equal(s.hauntings.porter.stage,'resolved'); assert.equal(s.clues.length,n1,'no duplicate clues after reload');
console.log('porter (stay) OK');
// the other ending
await load('porter');
await act('cupboard'); await until(x=>x.world.map==='corridor','entered 2');
await moveAxis('y', 130); await page.keyboard.down('KeyD');
await until(x=>x.world.dialog, 'Ambrose appears 2', 40000); await page.keyboard.up('KeyD');
await dialogs([/Clock off/]);
s = await until(x=>x.world.map==='lobby' && x.hauntings.porter.stage==='resolved','resolved 2');
assert.equal(s.hauntings.porter.choice,'leave'); assert(s.relics.includes('lamp_key'));
console.log('porter (leave) OK');

// ---------- 2. Vivienne: friendship-only ending ----------
await load('viv_decline');
await act('guest_room',[/^Talk$/, /^Tal/]);              // second talk the same day must be refused
s = await S(); assert.equal((await viv()).affinity, 85, 'two talks in one day give affinity once');
assert.equal((await viv()).talks, 1);
await act('guest_room',[/want a word/, /stay friends/, /Sit with/]);
v = await viv();
assert.equal(v.route,'friend'); assert.equal(v.declined,true); assert.equal(v.ending,'friend');
await reload();
v = await viv(); assert.equal(v.ending,'friend'); assert.equal(v.affinity, 85+5, 'reload does not repeat the ending reward');
console.log('friendship route OK');

// ---------- 3. Vivienne: dating ending ----------
await load('viv_accept');
await act('guest_room',[/want a word/, /Yes\. I would like/, /Suggest an evening/]);
v = await viv(); assert.equal(v.route,'dating'); assert.equal(v.ending,'dating');
const aff = v.affinity;
await reload();
v = await viv(); assert.equal(v.affinity, aff, 'reload does not repeat the date reward');
await page.screenshot({path:'build/shots/vivienne_dating.png'});
console.log('dating route OK');

}
// ---------- 4. Town loop and Vivienne's quest ----------
await load('viv_quest');
s = await S(); const cash0 = s.cash;
await act('door_town'); await until(x=>x.world.map==='town','town');
await page.screenshot({path:'build/shots/town.png'});
await act('door_cafe'); await until(x=>x.world.map==='cafe','cafe');
await act('barista',[/Buy a pastry/]);
s = await until(x=>x.carrying==='pastry','bought a pastry'); assert(s.cash < cash0,'the cafe sells things');
await act('door_out'); await until(x=>x.world.map==='town','back in town');
await act('door_antique'); await until(x=>x.world.map==='antique','antique');
await act('sketch');
await dialogs();
s = await until(x=>x.relationships.vivienne.steps.includes('sketch'),'sketch clue found');
await act('door_out'); await act('door_repair'); await until(x=>x.world.map==='repair','repair');
await act('rowan',[/Room 105/]);
s = await until(x=>x.rooms.room_105.condition!=='locked','Rowan repaired Room 105');
await act('door_out'); await act('door_hotel'); await until(x=>x.world.map==='lobby','hotel');
await act('door_105'); await until(x=>x.world.map==='room_105','room 105');
await act('panel'); s = await until(x=>x.relationships.vivienne.steps.includes('panel'),'panel clue found');
await act('door_out'); await until(x=>x.world.map==='lobby','lobby again');
// Vivienne is in room 101: give her the pastry, then report the three rooms
await act('door_101'); await until(x=>x.world.map==='room_101','room 101');
await act('guest_room',[/Give /, /Tell them/]);
await until(x=>x.relationships.vivienne.quest_done,'quest finished'); v = await viv(); assert.equal(v.quest_done,true); assert(v.affinity > 55,'quest and gift raised affinity');
await page.screenshot({path:'build/shots/viv_quest_done.png'});
console.log('town + quest OK');

console.log('PHASE4 OK console errors:', errs);
await browser.close(); srv.close();
process.exit(errs.length?1:0);
