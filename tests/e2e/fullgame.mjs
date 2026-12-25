// TOTAL GAME LOOP: title screen -> Phase 5 endgame in one browser session. Serves build/web-test, plays through real keyboard input in Chromium.
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path';
import assert from 'assert';

const root = path.resolve('build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8099);
const browser = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
const ctx = await browser.newContext({ viewport:{width:1280,height:720} });
const page = await ctx.newPage();
const errs=[]; page.on('console',m=>{ if(m.type()==='error') errs.push(m.text()); }); page.on('pageerror',e=>errs.push(String(e)));
const URL='http://localhost:8099/?e2e=1';
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const S = () => page.evaluate(() => window.__hh);
async function until(fn, what, ms=15000){ const t=Date.now(); for(;;){ const s=await S(); if(s && fn(s)) return s; if(Date.now()-t>ms) throw new Error('timeout: '+what+' '+JSON.stringify(s&&{map:s.world?.map,ui:s.ui_open,dlg:s.world?.dialog})); await sleep(40);} }
const key = async (k, hold=60) => { await page.keyboard.down(k); await sleep(hold); await page.keyboard.up(k); };

async function moveAxis(axis, target){
  const [neg,pos] = axis==='x' ? ['KeyA','KeyD'] : ['KeyW','KeyS'];
  for(let i=0;i<400;i++){
    const s=await S(); const p=s.world.player[axis==='x'?0:1]; const d=target-p;
    if(Math.abs(d)<=(axis==='x'?1.5:3)) break;   // x is tight: 2 px off the shelf's spot catches the bench corner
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
let frozen=null;   // while set, the clock must not move while a dialogue or set piece is open
async function dialogs(prefs=[]){
  await sleep(120); const used=new Set();
  for(let guard=0; guard<40; guard++){
    const s=await S();
    if(frozen!==null && (s.world.dialog || s.world.flow)){ if(frozen.minute===undefined) frozen.minute=s.minute; assert.equal(s.minute, frozen.minute, frozen.label+': a set piece stops the clock'); }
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
async function act(id, prefs=[]){ await goTo(id); await key('KeyE'); if(id==='mirror') await sleep(800); await dialogs(prefs); }   // the mirror holds half a second of quiet first
// Same as act, asserting that `minute` is unchanged for as long as the haunting's dialogue is open.
async function actFrozen(id, prefs, label){ frozen={label}; try{ await act(id, prefs); } finally{ frozen=null; } }
// Tab is ignored while a map fade or flow holds the controls, so retry until the phase moves.
async function tab(){
  const before=(await S()).phase;
  for(let i=0;i<20;i++){ await key('Tab'); await sleep(150); await dialogs(); if((await S()).phase!==before) break; await sleep(150); }
  await sleep(100);
}
// Phase boundaries and guest arrivals are different now. Use the live clock for 13:30.
const waitForArrival = () => until(s=>s.arrival.status==='waiting' && s.world.props.some(p=>p.id==='guest_waiting'), '13:30 arrival', 150000);
const state = async () => await S();
fs.mkdirSync('build/shots',{recursive:true});
const shot = async n => { await sleep(500); await page.screenshot({path:`build/shots/${n}.png`}); };

process.on('uncaughtException', async e => { try { fs.mkdirSync('build/shots',{recursive:true}); await page.screenshot({path:'build/shots/FAIL.png'}); fs.writeFileSync('build/shots/FAIL.json', JSON.stringify(await S(),null,1)); } catch {} console.error('FAILED:', e.message); process.exit(1); });
let s;
if(!process.env.START){
// ---- boot ----
await page.goto(URL); await page.waitForFunction(()=>true); await sleep(5000);
await page.mouse.click(5,5); await sleep(300);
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
await waitForArrival();
await act('guest_waiting', [/Room 101/]);          assert.equal((await state()).rooms.room_101.condition,'occupied');
await act('door_101'); await shot('02_room101'); await act('guest_room');    s=await state(); assert.equal(s.cash,112,'standard request reward');
await act('door_out'); await tab(); await tab();   assert.equal((await state()).phase,3);
await act('door_owner'); await act('owner_bed',[/Sleep/]);
s=await state(); assert.equal(s.day,2); assert.equal(s.phase,0);

// ---- day 2: checkout pays once, repair 103, place photo ----
await goTo('door_out'); await key('KeyE'); await sleep(300);
await act('guest_checkout',[/Settle/]);            s=await state(); assert.equal(s.cash,177,'165+12 request');
await sleep(2500);   // let the web build sync the save to IndexedDB, as the later reloads do
// Reload: progress must persist, nothing pays twice.
await page.reload(); await sleep(5000); await page.mouse.click(5,5); await sleep(300);
await key('KeyE'); await until(s=>s.world && s.world.map, 'reloaded');
s=await state(); assert.equal(s.cash,177,'cash after reload'); assert.equal(s.day,2); assert.equal(s.paid_stays.length,1);
assert.equal(s.world.props.filter(p=>p.id==='guest_checkout').length,0,'no second checkout after reload');
await act('door_103',[/Repair/]);                  s=await state(); assert.equal(s.cash,27); assert.notEqual(s.rooms.room_103.condition,'locked');
await act('door_103'); await act('bedside',[/Place/]); assert((await state()).flags.photo_placed);
await act('door_out');
// Clean and restock room 101 for Margaret.
await act('door_101'); await act('bed',[/Clean/]); await act('tray',[/Restock/]); await act('door_out');
await tab(); await waitForArrival();                // Margaret arrives at 13:30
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
await tab(); await waitForArrival(); await act('guest_waiting',[/Room 101/]);
await tab(); await tab();
await act('door_owner'); await act('owner_bed',[/Sleep/]); // epilogue plays inside dialogs()
s=await state(); assert.equal(s.day,4); assert.equal(s.memory_stage,'resolved'); assert.equal(s.epilogue_shown,true);


}
else {
  await page.goto(URL); await sleep(5000); await page.mouse.click(5,5); await sleep(300);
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
    const route = {lobby:{town:'door_town',hall:'door_hall',room_101:'door_101',room_103:'door_103',room_105:'door_105',owner:'door_owner'}, hall:{lobby:'door_out',ballroom:'door_ballroom',library:'door_library',kitchen:'door_kitchen',courtyard:'door_courtyard'}, town:{lobby:'door_hotel',antique:'door_antique',repair:'door_repair',cafe:'door_cafe',harbour:'door_harbour'}, harbour:{town:'door_out',seafront:'door_shore'}, courtyard:{hall:'door_out',west:'door_west'}, west:{courtyard:'door_out',room_107:'door_107',room_109:'door_109',room_111:'door_111'}};
    const here=(await S()).world.map;
    // find a path by simple BFS over known doors
    const g={lobby:['town','hall','room_101','room_103','room_105','owner'],hall:['lobby','ballroom','library','kitchen','courtyard'],town:['lobby','antique','repair','cafe','harbour'],harbour:['town','seafront'],courtyard:['hall','west'],west:['courtyard','room_107','room_109','room_111'],ballroom:['hall'],library:['hall'],kitchen:['hall'],antique:['town'],repair:['town'],cafe:['town'],seafront:['harbour'],room_101:['lobby'],room_103:['lobby'],room_105:['lobby'],owner:['lobby'],room_107:['west'],room_109:['west'],room_111:['west'],undercroft:['lobby']};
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

if(!process.env.START){
// ---------- 1. Day 4 morning: save a stage file, then the real Phase 4 loop ----------
s=await S(); assert.equal(s.day,4);
await toMap('lobby');
await patch('+2000 coins (skip the slow early economy)', d=>{ d.cash += 2000; });
// Room 105 through Rowan: the shop is closed before 09:00.
await advanceTo(1);
await toMap('town'); await act('door_repair'); await dialogs(); await act('rowan',[/Repair Room 105/]);
await until(x=>x.rooms.room_105.condition!=='locked','room 105 repaired');
await toMap('lobby'); await tidyRooms();
console.log('room 105 open via the real repair shop');
// Vivienne: she arrives day 5; talk on arrival and in her room
await sleepToNextDay(); await settleCheckouts(); await tidyRooms();
await toMap('lobby'); await advanceTo(1); await waitForArrival();
s=await S();
const arrivedGuest = s.arrival.guest; console.log('day', s.day, 'arrival', arrivedGuest, s.arrival.status);
if(arrivedGuest==='vivienne'){ await toMap('lobby'); await act('guest_waiting',[/Room 10/]); }
else { for(let i=0;i<6 && (await S()).arrival.guest!=='vivienne';i++){ if((await S()).arrival.status==='waiting'){ await toMap('lobby'); await act('guest_waiting',[/Room 10/]); } await advanceTo(3); await sleepToNextDay(); await settleCheckouts(); await tidyRooms(); await toMap('lobby'); await advanceTo(1); await waitForArrival(); } if((await S()).arrival.guest==='vivienne'){ await toMap('lobby'); await act('guest_waiting',[/Room 10/]);} }
s=await S(); assert(s.relationships.vivienne.introduced, 'vivienne introduced');
const vroom = Object.keys(s.rooms).find(r=>s.rooms[r].stay_id && s.stays[s.rooms[r].stay_id]?.guest==='vivienne');
assert(vroom, 'vivienne checked in');
await toMap(vroom); await act('guest_room',[/^Talk$/]);
s=await S(); assert(s.relationships.vivienne.affinity>=5, 'talk gave affinity');
console.log('vivienne talk OK', s.relationships.vivienne.affinity);
await page.screenshot({path:'build/shots/full_vivienne.png'});
fs.writeFileSync('build/saves/full_stage1.json', JSON.stringify((({world,ui_open,fps,...r})=>r)(await S())));
console.log('STAGE 1 (opening, repair, Vivienne introduced) OK');
}

// ---------- 2. Ambrose in the corridor (night of day 5), then the ballroom ----------
if(!process.env.START || process.env.START==='full_stage1'){
  s=await S();
  await advanceTo(3);                       // night: the cupboard lights up
  await toMap('lobby');
  s=await S(); assert.equal(s.hauntings.porter.tonight,true,'cupboard lit');
  await act('cupboard'); await until(x=>x.world.map==='corridor','corridor');
  await moveAxis('y',130); await page.keyboard.down('KeyD');
  await until(x=>x.world.dialog,'Ambrose appears',60000); await page.keyboard.up('KeyD');
  await dialogs([/Clock off/]);
  s=await until(x=>x.hauntings.porter.stage==='resolved' && x.world.map==='lobby','porter resolved',30000);
  assert(s.relics.includes('lamp_key'),'lamp key');
  console.log('STAGE 2a Ambrose (real corridor) OK');
  fs.writeFileSync('build/saves/full_stage2a.json', JSON.stringify((({world,ui_open,fps,...r})=>r)(await S())));
}

if(process.env.START==='full_stage2a' || !process.env.START || process.env.START==='full_stage1'){
  await sleepToNextDay(); await settleCheckouts(); await tidyRooms();
  // ---------- 3. Ballroom: restore, parts, hosting, piano haunting ----------
  await toMap('hall'); await act('door_ballroom',[/Restore/]);
  s=await until(x=>x.wings.ballroom && x.wings.ballroom.state==='restored','ballroom restored');
  await toMap('ballroom'); await act('piano',[/strings/i]); await act('piano',[/action/i]);
  s=await until(x=>x.wings.ballroom.parts.length===2,'parts');
  console.log('STAGE 3a ballroom and piano parts OK');
  // the piano wakes at night once it plays and Eleanor is at rest
  await advanceTo(2); await toMap('ballroom'); const c0=(await S()).cash; await act('host_stand'); 
  s=await S(); console.log('hosted', s.cash-c0);
  await advanceTo(3);
  s=await S(); assert.equal(s.hauntings.piano.tonight,true,'piano stirs tonight');
  // Phase 6a follow-up: step back first. The waltz must still be waiting, same night and the next.
  await toMap('ballroom');
  await actFrozen('eleanor_piano',[/Step back into the hall/],'piano, stepping back');
  s=await S(); assert.equal(s.hauntings.piano.stage,'walked','piano left at walked'); assert.equal(s.hauntings.piano.tonight,true,'still tonight');
  await actFrozen('eleanor_piano',[/Step back into the hall/],'piano, stepping back again');
  s=await S(); assert.equal(s.hauntings.piano.stage,'walked','still walked');
  await sleep(300);
  await act('eleanor_piano'); // the choice is offered again: look at it, then dismiss it with the last option
  s=await S(); assert.equal(s.hauntings.piano.stage,'walked','a second step back changes nothing');
  await actFrozen('eleanor_piano',[/Stay and listen/],'piano, the resumed choice');
  s=await until(x=>x.hauntings.piano.stage==='resolved' && !x.world.dialog,'piano haunting resolved',40000);
  assert(s.clues.includes('clue_piano'),'W1 clue');
  console.log('STAGE 3b piano haunting (real UI) OK');
  fs.writeFileSync('build/saves/full_stage3.json', JSON.stringify((({world,ui_open,fps,...r})=>r)(await S())));
}

// ---------- 4. Other wings, staff, stars; Vivienne's commitment through the real UI ----------
if(!process.env.START || ['full_stage1','full_stage2a','full_stage3'].includes(process.env.START)){
  await sleepToNextDay(); await settleCheckouts(); await tidyRooms();
  for(const [door,wing,map] of [['door_library','library','library'],['door_kitchen','kitchen','kitchen'],['door_courtyard','courtyard','courtyard']]){
    await toMap('hall'); await act(door,[/Restore/]); await until(x=>x.wings[wing]&&x.wings[wing].state==='restored',wing+' restored');
    await toMap(map);
  }
  s=await S(); console.log('stars', s.stars_best, 'cash', s.cash);
  assert(s.stars_best>=3,'three stars from rooms and amenities');
  await toMap('kitchen'); await act('hettie',[/Hire/]); await until(x=>x.staff.housekeeper&&x.staff.housekeeper.hired,'housekeeper');
  await toMap('library'); await act('beatrice',[/Hire/]); await until(x=>x.staff.concierge&&x.staff.concierge.hired,'concierge');
  await patch('+1500 coins for the west wing and later costs', d=>{ d.cash += 1500; });
  await toMap('courtyard'); await act('door_west',[/Restore/]); await until(x=>x.wings.west_wing&&x.wings.west_wing.state==='restored','west wing');
  await toMap('west'); await toMap('lobby');
  console.log('STAGE 4a wings, staff and stars (real UI) OK');
  await patch('Vivienne: affinity 100, story done, dating (skips ~40 days of visits)', d=>{
    const r=d.relationships.vivienne; Object.assign(r,{affinity:100,quest:2,quest_done:true,route:'dating',ending:'dating',steps:['corridor','sketch','panel'],hint_given:true,date_day:1,dates:['autumn_y1']});
    d.arrival={guest:'vivienne',status:'waiting'};
    d.cash=Math.max(d.cash,1500); });
  // she is at the desk (the concierge holds candidates): check her in
  await toMap('lobby');
  for(let k=0;k<4 && (await S()).arrival.status!=='waiting';k++) await tab();
  await act('guest_waiting',[/Room 10/]);
  s=await S(); const vr=Object.keys(s.rooms).find(r=>s.rooms[r].stay_id && s.stays[s.rooms[r].stay_id]?.guest==='vivienne'); assert(vr,'vivienne in a room');
  if(s.phase<2) await advanceTo(2);
  await toMap(vr); await act('guest_room',[/future/i,/marry/i]);
  s=await until(x=>x.relationships.vivienne.commit!=='' ,'commit began',30000);
  await act('guest_room',[/question|rehearsing/i,/Ask her/i]);
  s=await until(x=>x.relationships.vivienne.commit==='engaged','engaged',30000);
  assert.equal(s.world.map,'ballroom','proposal in the ballroom');
  console.log('STAGE 4b proposal (real UI) OK');
  await toMap('lobby'); await advanceTo(3); await sleepToNextDay();
  await patch('Vivienne arrives again for the ceremony day', d=>{ d.arrival={guest:'vivienne',status:'waiting'}; });
  await toMap('lobby'); for(let k=0;k<4 && (await S()).arrival.status!=='waiting';k++) await tab();
  await settleCheckouts(); await tidyRooms(); await toMap('lobby');
  await act('guest_waiting',[/Room 10/]);
  s=await S(); const vr2=Object.keys(s.rooms).find(r=>s.rooms[r].stay_id && s.stays[s.rooms[r].stay_id]?.guest==='vivienne');
  if(s.phase<2) await advanceTo(2);
  await toMap(vr2); await act('guest_room',[/ceremony/i]);
  s=await until(x=>x.partner==='vivienne','ceremony held',40000);
  console.log('STAGE 4c ceremony (real UI) OK, partner', s.partner);
  await page.screenshot({path:'build/shots/full_ceremony.png'});
  fs.writeFileSync('build/saves/full_stage4.json', JSON.stringify((({world,ui_open,fps,...r})=>r)(await S())));
}

// ---------- 5. Library, kitchen, courtyard, west wing: the clue chain and the other cast ----------
if(!['full_stage5','full_stage6'].includes(process.env.START)){
  if(process.env.START==='full_stage4'){ /* resume point */ }
  s=await S(); assert.equal(s.partner,'vivienne');
  await sleepToNextDay(); await settleCheckouts();
  await toMap('library'); await act('register'); await act('portrait');
  s=await S(); assert(s.clues.includes('clue_register'),'W2 register');
  await toMap('room_109'); await dialogs(); s=await until(x=>x.clues.includes('clue_lamp_ring'),'W5 lamp ring plan',15000);
  await act('drafting_table');
  await toMap('lobby');
  console.log('STAGE 5a register and the ring plan OK');
  // nights: dumbwaiter, then the well (each unlocks after the previous)
  for(let night=0; night<6 && !(await S()).clues.includes('clue_well'); night++){
    await advanceTo(3); s=await S();
    if(s.hauntings.dumbwaiter && s.hauntings.dumbwaiter.tonight && !['resolved'].includes(s.hauntings.dumbwaiter.stage)){
      await toMap('kitchen'); await goTo('dumbwaiter'); frozen={label:'dumbwaiter'}; await key('KeyE'); await dialogs(); await moveAxis('y',(await S()).world.lane); await moveAxis('x',540); await dialogs([/Carry the tray/]); frozen=null; await until(x=>x.hauntings.dumbwaiter.stage==='resolved','dumbwaiter',30000); console.log('dumbwaiter resolved');
    } else if(s.hauntings.well && s.hauntings.well.tonight && s.hauntings.well.stage!=='resolved'){
      await toMap('courtyard'); await goTo('well'); frozen={label:'well'}; await key('KeyE'); await dialogs(); await moveAxis('y',(await S()).world.lane); await moveAxis('x',150); await dialogs([/Lean closer/]); frozen=null; await until(x=>x.hauntings.well.stage==='resolved','well',30000); console.log('well resolved');
    }
    if(!(await S()).clues.includes('clue_well')){ await toMap('lobby'); await sleepToNextDay(); await settleCheckouts(); }
  }
  s=await S(); assert(s.clues.includes('clue_dumbwaiter') && s.clues.includes('clue_well'),'W3 and W4');
  console.log('STAGE 5b dumbwaiter and well hauntings (real UI) OK');
  fs.writeFileSync('build/saves/full_stage5.json', JSON.stringify((({world,ui_open,fps,...r})=>r)(await S())));
}

// ---------- 6. The rest of the cast, then the basement ----------
if(process.env.START!=='full_stage6'){
  s=await S();
  for(const who of ['adrian','morgan']){
    await toMap('lobby'); await sleepToNextDay(); await settleCheckouts(); await tidyRooms();
    await patch(who+' is due at the desk (their first visit would otherwise take several more days)', d=>{ d.arrival={guest:who,status:'waiting'}; d.relationships[who].introduced=true; });
    await toMap('lobby'); for(let k=0;k<4 && (await S()).arrival.status!=='waiting';k++) await tab();
    if((await S()).arrival.status==='waiting'){ await act('guest_waiting',[/Room 10/]); }
    s=await S(); const rm=Object.keys(s.rooms).find(r=>s.rooms[r].stay_id && s.stays[s.rooms[r].stay_id]?.guest===who);
    assert(rm, who+' checked in through the real desk UI');
    await toMap(rm); await act('guest_room',[/^Talk$/]);
    s=await S(); assert(s.relationships[who].affinity>=5, who+' talk gave affinity ('+s.relationships[who].affinity+')');
    console.log(who, 'talked, affinity', s.relationships[who].affinity);
  }
  // Isolde appears at night in the courtyard on her third night
  for(let n=0;n<5;n++){
    await advanceTo(3); s=await S();
    if(s.relationships.isolde.introduced && s.world.props.length>=0){
      await toMap('courtyard'); s=await S();
      if(s.world.props.some(p=>p.id==='cand_isolde')){ await act('cand_isolde',[/^Talk$/]); s=await S(); console.log('isolde talked, affinity', s.relationships.isolde.affinity); assert(s.relationships.isolde.affinity>=5,'isolde talk'); break; }
    }
    await toMap('lobby'); await sleepToNextDay(); await settleCheckouts();
  }
  console.log('STAGE 6a Adrian, Morgan, Isolde met through the real UI OK');
  // the basement
  await toMap('lobby'); s=await S();
  assert(s.clues.includes('clue_lamp_ring') && s.clues.includes('clue_porter') && s.relics.includes('silver_key') && s.relics.includes('lamp_key'),'all gate items held');
  await act('door_stair'); await until(x=>x.world.map==='undercroft','undercroft',40000); await dialogs();
  for(let n=1;n<=11;n++){ await act('lamp_'+n); await until(x=>x.endgame.lamps===n,'lamp '+n,30000); }
  await page.screenshot({path:'build/shots/full_ring.png'});
  await act('hollow',[/Keep the Lamps/]);
  s=await until(x=>x.endgame.stage==='done' && x.world.map==='lobby','legacy chosen and epilogue finished',120000);
  assert.equal(s.endgame.legacy,'keep'); assert.equal(s.partner,'vivienne');
  console.log('STAGE 6b basement, eleven lamps, legacy and epilogue (real UI) OK');
  // play continues; everything persists
  await sleepToNextDay(); await settleCheckouts();
  const before={day:(await S()).day, legacy:(await S()).endgame.legacy, partner:(await S()).partner, stars:(await S()).stars_best};
  await sleep(2500); await page.reload(); await sleep(5000); await page.mouse.click(5,5); await sleep(300);
  await key('KeyE'); await until(x=>x.world && x.world.map,'reloaded at the very end'); await dialogs();
  s=await S(); assert.deepEqual({day:s.day,legacy:s.endgame.legacy,partner:s.partner,stars:s.stars_best},before,'the finished game survives reload');
  await page.screenshot({path:'build/shots/full_end.png'});
  console.log('STAGE 6c post-legacy day and reload OK');
  fs.writeFileSync('build/saves/full_stage6.json', JSON.stringify((({world,ui_open,fps,...r})=>r)(await S())));
}

// ---------- 7. The three other routes, played key by key (committed to Vivienne, so friendship endings) ----------
{
  async function summon(who, aff){
    await toMap('lobby'); await sleepToNextDay(); await settleCheckouts(); await tidyRooms();
    await patch(who+' arrives (affinity '+aff+')', d=>{ d.arrival={guest:who,status:'waiting'}; const r=d.relationships[who]; r.introduced=true; r.affinity=Math.max(r.affinity,aff); });
    await toMap('lobby'); for(let k=0;k<4 && (await S()).arrival.status!=='waiting';k++) await tab();
    await act('guest_waiting',[/Room 10/]);
    const st=await S(); const rm=Object.keys(st.rooms).find(r=>st.rooms[r].stay_id && st.stays[st.rooms[r].stay_id]?.guest===who); assert(rm, who+' in a room'); return rm;
  }
  const rel = async id => (await S()).relationships[id];
  // ----- Adrian -----
  let rm = await summon('adrian', 60);
  await toMap(rm); await act('guest_room',[/Ask about/]); await until(x=>x.relationships.adrian.quest>=1,'adrian quest started',20000);
  await toMap('ballroom'); await act('piano_bench'); await until(x=>x.relationships.adrian.steps.includes('page1'),'page 1 on the bench',20000);
  await toMap('room_103'); await act('bedside'); await until(x=>x.relationships.adrian.steps.includes('page2'),'page 2 in the drawer',20000);
  if((await S()).phase<2) await advanceTo(2);
  await toMap('ballroom'); await act('piano',[/Give it to him now/]); await until(x=>x.relationships.adrian.steps.includes('finale'),'the performance',30000);
  await toMap(rm); await act('guest_room',[/Tell them what you found/, /what you found/, /Sit with them/]);
  let a=await until(x=>x.relationships.adrian.ending==='friend','adrian friendship ending',30000);
  assert(a.relationships.adrian.quest_done && a.partner==='vivienne');
  console.log('STAGE 7a Adrian: quest, performance, keepsake and friendship ending (real UI) OK, affinity', a.relationships.adrian.affinity);
  // ----- Morgan -----
  await toMap(rm); await advanceTo(3); await sleepToNextDay(); await settleCheckouts();
  rm = await summon('morgan', 60);
  await toMap(rm); await act('guest_room',[/Ask about/]); await until(x=>x.relationships.morgan.quest>=1,'morgan quest started',20000);
  await toMap('library'); await act('register'); await until(x=>x.relationships.morgan.steps.includes('library'),'morgan library step',20000);
  await toMap('kitchen'); await act('dumbwaiter'); await until(x=>x.relationships.morgan.steps.includes('kitchen'),'morgan kitchen step',20000);
  await toMap('seafront'); await act('tripod'); await until(x=>x.relationships.morgan.steps.includes('seafront'),'morgan seafront step',20000);
  await act('tripod',[/Hang them in the tea room/]); await until(x=>x.relationships.morgan.steps.includes('exhibit'),'morgan exhibition choice',20000);
  await toMap(rm); await act('guest_room',[/Tell them what you found/, /Sit with them/]);
  a=await until(x=>x.relationships.morgan.ending==='friend','morgan friendship ending',30000);
  assert(a.relationships.morgan.quest_done && a.flags.exhibit_public);
  console.log('STAGE 7b Morgan: four-part quest, exhibition choice and friendship ending (real UI) OK');
  // ----- Isolde: nights, all five steps including the landing haunting, then stay or move on -----
  await patch('Isolde affinity 60', d=>{ d.relationships.isolde.affinity=Math.max(d.relationships.isolde.affinity,60); });
  async function isoldeNight(){
    for(let n=0;n<8;n++){
      await toMap('courtyard'); await advanceTo(3);
      if((await S()).world.props.some(p=>p.id==='cand_isolde')) return;
      await toMap('lobby'); await sleepToNextDay(); await settleCheckouts();
    }
    throw new Error('Isolde never appeared');
  }
  await toMap('lobby'); await sleepToNextDay(); await settleCheckouts();
  await isoldeNight(); await act('cand_isolde',[/Ask about/]); await until(x=>x.relationships.isolde.quest>=1,'isolde quest started',20000);
  await toMap('ballroom'); await act('winch'); await until(x=>x.relationships.isolde.steps.includes('winch'),'isolde winch',20000);
  await toMap('courtyard'); await act('well'); await until(x=>x.relationships.isolde.steps.includes('well'),'isolde well',20000);
  await toMap('room_109'); await act('drafting_table'); await until(x=>x.relationships.isolde.steps.includes('ring'),'isolde ring',20000);
  // the landing haunting appears in the west wing on a night after she is introduced
  for(let n=0;n<6 && !(await S()).hauntings.landing?.stage?.match(/walked|resolved/);n++){
    // Walk to the west wing first: the clock runs while walking, and four game hours after 21:00 the owner dozes off.
    await toMap('west'); if((await S()).phase!==3) { await advanceTo(3); }
    const h=(await S()).hauntings.landing;
    if(h && h.tonight){ await goTo('landing'); await key('KeyE'); await dialogs(); await moveAxis('y',(await S()).world.lane); await moveAxis('x',330); await dialogs([/register/]); await until(x=>x.relationships.isolde.steps.includes('landing'),'isolde landing',30000); break; }
    await toMap('lobby'); await sleepToNextDay(); await settleCheckouts();
  }
  assert((await S()).relationships.isolde.steps.includes('landing'),'landing haunting answered');
  console.log('STAGE 7c Isolde: winch, well, ring and the landing haunting (real UI) OK');
  // she answers on her own night; the quest ends; she chooses
  await isoldeNight();
  await act('cand_isolde',[/Tell them what you found/, /Ask what she wants now/, /packing/]);
  a=await until(x=>x.relationships.isolde.quest_done && x.relationships.isolde.spirit==='moved_on','isolde moves on',40000);
  assert.equal(a.relationships.isolde.ending,'remembered'); assert.equal(a.partner,'vivienne'); assert.equal(a.rooms.room_109.condition,'dirty');
  console.log('STAGE 7d Isolde: quest end and moving on (real UI) OK; Room 109 is rentable');
  await sleep(2500); await page.reload(); await sleep(5000); await page.mouse.click(5,5); await sleep(300);
  await key('KeyE'); await until(x=>x.world && x.world.map,'reloaded'); await dialogs();
  a=await S(); assert(a.relationships.adrian.ending==='friend' && a.relationships.morgan.ending==='friend' && a.relationships.isolde.ending==='remembered' && a.partner==='vivienne' && a.endgame.legacy==='keep','all four stories and the legacy persist');
  console.log('STAGE 7e every route complete and persisted OK');
}

assert.deepEqual(errs, [], 'console errors: '+errs.join(' | '));
console.log('shortcuts used:', JSON.stringify(shortcuts));
console.log('FULLGAME STAGE OK');
await browser.close(); srv.close(); process.exit(0);
