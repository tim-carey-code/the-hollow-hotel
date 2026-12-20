// TOTAL GAME LOOP: title screen -> Phase 5 endgame in one browser session. Serves build/web, plays through real keyboard input in Chromium.
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path';
import assert from 'assert';

const root = path.resolve('build/web');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8101);
const browser = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
const ctx = await browser.newContext({ viewport:{width:1280,height:720} });
const page = await ctx.newPage();
const errs=[]; page.on('console',m=>{ if(m.type()==='error') errs.push(m.text()); }); page.on('pageerror',e=>errs.push(String(e)));
const URL='http://localhost:8101/?e2e=1';
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const S = () => page.evaluate(() => window.__hh);
async function until(fn, what, ms=15000){ const t=Date.now(); for(;;){ const s=await S(); if(s && fn(s)) return s; if(Date.now()-t>ms) throw new Error('timeout: '+what+' '+JSON.stringify(s&&{map:s.world?.map,ui:s.ui_open,dlg:s.world?.dialog})); await sleep(40);} }
const key = async (k, hold=60) => { await page.keyboard.down(k); await sleep(hold); await page.keyboard.up(k); };

async function moveAxis(axis, target){
  const [neg,pos] = axis==='x' ? ['KeyA','KeyD'] : ['KeyW','KeyS'];
  for(let i=0;i<400;i++){
    const s=await S(); const p=s.world.player[axis==='x'?0:1]; const d=target-p;
    if(Math.abs(d)<=3) break;
    const k = d>0?pos:neg;
    await page.keyboard.down(k); await sleep(Math.min(120, Math.max(20, Math.abs(d)/90*1000*0.6))); await page.keyboard.up(k); await sleep(25);
  }
}
async function goTo(id){
  const s=await S(); const prop=s.world.props.find(p=>p.id===id); assert(prop, 'no prop '+id+' on '+s.world.map+': '+s.world.props.map(p=>p.id));
  const [sx,sy]=prop.stand;
  await moveAxis('y', s.world.lane); await moveAxis('x', sx); await moveAxis('y', sy);
}
// Answer dialogs until none remain. prefs: regexes tried in order against option labels.
async function dialogs(prefs=[]){
  await sleep(120); const used=new Set();
  for(let guard=0; guard<40; guard++){
    const s=await S();
    if(!s.world.dialog || !s.world.dialog.options){ if(s.ui_open===0) return; await sleep(60); continue; }
    const opts=s.world.dialog.options; let idx=-1;
    for(const re of prefs){ if(used.has(re)) continue; idx=opts.findIndex(o=>re.test(o)); if(idx>=0){ used.add(re); break; } }
    if(idx<0) idx = opts.length===1 ? 0 : opts.length-1;
    let cur=s.world.dialog.focus;
    while(cur!==idx){ await key('KeyS'); cur=(cur+1)%opts.length; }
    await key('KeyE'); await sleep(200);
  }
  throw new Error('dialog loop did not end');
}
async function act(id, prefs=[]){ await goTo(id); await key('KeyE'); await dialogs(prefs); }
async function tab(){ await key('Tab'); await dialogs(); await sleep(100); }
const state = async () => await S();
fs.mkdirSync('build/shots',{recursive:true});
const shot = async n => { await sleep(500); await page.screenshot({path:`build/shots/${n}.png`}); };

process.on('uncaughtException', async e => { try { fs.mkdirSync('build/shots',{recursive:true}); await page.screenshot({path:'build/shots/FAIL.png'}); fs.writeFileSync('build/shots/FAIL.json', JSON.stringify(await S(),null,1)); } catch {} console.error('FAILED:', e.message); process.exit(1); });
let s;
if(!process.env.START){
// ---- boot ----
await page.goto(URL); await page.waitForFunction(()=>true); await sleep(5000);
await page.mouse.click(640,360); await sleep(300);
await key('KeyE'); // Title: focused button (New Game, no save yet)
await until(s=>s.world && s.world.map==='lobby', 'lobby loaded');
await dialogs();                                   // intro text
s=await state(); assert.equal(s.day,1); assert.equal(s.cash,100);
await shot('01_lobby_morning');

// ---- day 1 ----
await act('ledger', [/Close/]);                    assert((await state()).clues.includes('clue_ledger'));
await act('wallpaper');                            assert((await state()).clues.includes('clue_photo'));
await act('shelf', [/Take/]);                      assert.equal((await state()).carrying,'candle');
await tab();                                       assert.equal((await state()).phase,1);
await act('guest_waiting', [/Room 101/]);          assert.equal((await state()).rooms.room_101.condition,'occupied');
await act('door_101'); await shot('02_room101'); await act('guest_room');    s=await state(); assert.equal(s.cash,120,'request reward');
await act('door_out'); await tab(); await tab();   assert.equal((await state()).phase,3);
await act('door_owner'); await act('owner_bed',[/Sleep/]);
s=await state(); assert.equal(s.day,2); assert.equal(s.phase,0);

// ---- day 2: checkout pays once, repair 103, place photo ----
await goTo('door_out'); await key('KeyE'); await sleep(300);
await act('guest_checkout',[/Settle/]);            s=await state(); assert.equal(s.cash,185,'165+20 request');
await sleep(300);
// Reload: progress must persist, nothing pays twice.
await page.reload(); await sleep(5000); await page.mouse.click(640,360); await sleep(300);
await key('KeyE'); await until(s=>s.world && s.world.map, 'reloaded');
s=await state(); assert.equal(s.cash,185,'cash after reload'); assert.equal(s.day,2); assert.equal(s.paid_stays.length,1);
assert.equal(s.world.props.filter(p=>p.id==='guest_checkout').length,0,'no second checkout after reload');
await act('door_103',[/Repair/]);                  s=await state(); assert.equal(s.cash,35); assert.notEqual(s.rooms.room_103.condition,'locked');
await act('door_103'); await act('bedside',[/Place/]); assert((await state()).flags.photo_placed);
await act('door_out');
// Clean and restock room 101 for Margaret.
await act('door_101'); await act('bed',[/Clean/]); await act('tray',[/Restock/]); await act('door_out');
await tab();                                        // afternoon: Margaret arrives
await act('guest_waiting',[/Room 101/]);
await tab(); await tab();                           // night, haunting begins (bell dialog handled inside tab)
s=await state(); assert.equal(s.phase,3); assert.equal(s.haunt_tonight,true);
await shot('03_lobby_night');

// ---- Eleanor ----
await act('door_103');                              // door-opens beat
assert.equal((await state()).world.map,'room_103');
await act('mirror',[/Turn around/]);                 // memory begins
s=await state(); assert.equal(s.world.map,'memory_103'); assert.equal(s.memory_stage,'active');
await shot('04_memory');
await act('eleanor');                                // meet her
await act('memory_letter');
console.log('before decide', JSON.stringify((await state()).clues));
await act('eleanor',[/unsent/, /myself/, /carry it/]); // two wrong answers give hints, then the right one
s=await state(); assert.equal(s.memory_stage,'resolved'); assert(s.relics.includes('silver_key'));
assert.equal(s.world.map,'room_103');
await act('door_out');
assert((await state()).world.props.some(p=>p.id==='door_stair'),'sealed stairwell revealed');

// ---- sleep through days 2 and 3 ----
await act('door_owner'); await shot('05_owner'); await act('owner_bed',[/Sleep/]); s=await state(); assert.equal(s.day,3);
await goTo('door_out'); await key('KeyE'); await sleep(300);
await act('guest_checkout',[/Settle/]);
await tab(); await act('guest_waiting',[/Room 101/]);
await tab(); await tab();
await act('door_owner'); await act('owner_bed',[/Sleep/]); // epilogue plays inside dialogs()
s=await state(); assert.equal(s.day,4); assert.equal(s.memory_stage,'resolved'); assert.equal(s.epilogue_shown,true);


}
else {
  await page.goto(URL); await sleep(5000); await page.mouse.click(640,360); await sleep(300);
  await key('KeyE'); await until(x=>x.world && x.world.map,'title'); await dialogs();
  const sv=fs.readFileSync('build/saves/'+process.env.START+'.json','utf8');
  await page.evaluate(x=>{ window.__hh_cmd='load:'+x; }, sv); await sleep(2000); await until(x=>x.world && x.world.props && x.world.props.length>0,'loaded start',60000); await dialogs();
}
// ======================================================================
// Continuation: Phases 4 and 5 through the real UI in the SAME session.
// Time shortcuts (all via the e2e load channel, logged): coins and affinity. Everything else is played.
// ======================================================================
const shortcuts = [];
async function patch(label, fn){
  const cur = await S(); const d = JSON.parse(JSON.stringify(cur)); delete d.world; delete d.ui_open; delete d.fps;
  fn(d); shortcuts.push(label);
  await page.evaluate(x=>{ window.__hh_cmd='load:'+JSON.stringify(x); }, d);
  await sleep(1500); await until(x=>x.world && x.world.props && x.world.props.length>0, 'reloaded after patch '+label, 60000); await dialogs();
}
async function toMap(map){
  for(let i=0;i<8;i++){
    const m=(await S()).world.map; if(m===map) return;
    const route = {lobby:{town:'door_town',hall:'door_hall',room_101:'door_101',room_103:'door_103',room_105:'door_105',owner:'door_owner'}, hall:{lobby:'door_out',ballroom:'door_ballroom',library:'door_library',kitchen:'door_kitchen',courtyard:'door_courtyard'}, town:{lobby:'door_hotel',antique:'door_antique',repair:'door_repair',cafe:'door_cafe',seafront:'door_seafront'}, courtyard:{hall:'door_out',west:'door_west'}, west:{courtyard:'door_out',room_107:'door_107',room_109:'door_109',room_111:'door_111'}};
    const here=(await S()).world.map;
    // find a path by simple BFS over known doors
    const g={lobby:['town','hall','room_101','room_103','room_105','owner'],hall:['lobby','ballroom','library','kitchen','courtyard'],town:['lobby','antique','repair','cafe','seafront'],courtyard:['hall','west'],west:['courtyard','room_107','room_109','room_111'],ballroom:['hall'],library:['hall'],kitchen:['hall'],antique:['town'],repair:['town'],cafe:['town'],seafront:['town'],room_101:['lobby'],room_103:['lobby'],room_105:['lobby'],owner:['lobby'],room_107:['west'],room_109:['west'],room_111:['west'],undercroft:['lobby']};
    const q=[[here,[]]]; const seen=new Set([here]); let path=null;
    while(q.length){ const [n,p]=q.shift(); if(n===map){ path=p; break; } for(const nx of g[n]||[]){ if(!seen.has(nx)){ seen.add(nx); q.push([nx,[...p,nx]]); } } }
    assert(path, 'no route '+here+' -> '+map);
    const nxt=path[0]; let door;
    if(route[here] && route[here][nxt]) door=route[here][nxt]; else door='door_out';
    if(here==='ballroom'||here==='library'||here==='kitchen'||here==='seafront'||here==='antique'||here==='repair'||here==='cafe'||here.startsWith('room_')&&!['room_101','room_103','room_105'].includes(here)||here==='owner'||here==='room_101'||here==='room_103'||here==='room_105'||here==='undercroft') door='door_out';
    if(here==='hall'&&nxt==='lobby') door='door_out';
    console.log('  toMap', here, '->', nxt, 'via', door);
    await act(door); await dialogs(); await sleep(300);
  }
  assert.equal((await S()).world.map, map, 'toMap '+map);
}
async function tidyRooms(){
  const s0=await S();
  for(const rid of ['room_101','room_103','room_105','room_107','room_111']){
    const c=(await S()).rooms[rid].condition;
    if(c==='dirty'||c==='needs_prep'){ await toMap(rid); if((await S()).rooms[rid].condition==='dirty') await act('bed',[/Clean/]); if((await S()).rooms[rid].condition==='needs_prep') await act('tray',[/Restock/]); }
  }
}
async function sleepToNextDay(){
  await toMap('owner'); const d=(await S()).day; await act('owner_bed',[/Sleep/]);
  await until(x=>x.day===d+1,'next day'); await dialogs();
}
async function advanceTo(phase){ for(let i=0;i<4 && (await S()).phase<phase;i++){ await tab(); } }
async function settleCheckouts(){
  let s=await S();
  while(s.world.props.some(p=>p.id==='guest_checkout')){ await toMap('lobby'); await act('guest_checkout',[/Settle/]); s=await S(); }
}


await toMap('lobby'); await goTo('door_hall');
let q=await S(); console.log('player',q.world.player, 'flow',q.world.flow, 'ui',q.ui_open);
await key('KeyE'); await sleep(1500); q=await S(); console.log('after E', q.world.map, q.world.flow, q.ui_open, JSON.stringify(q.world.dialog||null).slice(0,200));
await browser.close(); srv.close(); process.exit(0);
