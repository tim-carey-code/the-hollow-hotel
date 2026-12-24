// Full-game E2E: serves build/web-test, plays 3+ days through real keyboard input in Chromium.
import { chromium, firefox, webkit } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path';
import assert from 'assert';

const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});});
await new Promise((resolve, reject) => { srv.once('error', reject); srv.listen(0, '127.0.0.1', resolve); });
const kind = process.env.HH_BROWSER || 'chromium';
const engine = { chromium, firefox, webkit }[kind] || chromium;
const launch = kind === 'chromium'
  ? { executablePath: process.env.CHROMIUM_PATH || '/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] }
  : {};
console.log('browser:', kind);
const browser = await engine.launch(launch);
const ctx = await browser.newContext({ viewport:{width:1280,height:720} });
const page = await ctx.newPage();
const errs=[]; page.on('console',m=>{ if(m.type()==='error') errs.push(m.text()); }); page.on('pageerror',e=>errs.push(String(e)));
const URL=`http://127.0.0.1:${srv.address().port}/?e2e=1`;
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
async function act(id, prefs=[]){ await goTo(id); await key('KeyE'); if(id==='mirror') await sleep(800); await dialogs(prefs); }   // the mirror holds half a second of quiet first
// Tab is ignored while a map fade or flow holds the controls, so retry until the phase moves.
async function tab(){
  const before=(await S()).phase;
  for(let i=0;i<20;i++){ await key('Tab'); await sleep(150); await dialogs(); if((await S()).phase!==before) break; await sleep(150); }
  await sleep(100);
}
// Tab jumps to noon, not 13:30. Let the real clock bring the guest in.
const waitForArrival = () => until(s=>s.arrival.status==='waiting' && s.world.props.some(p=>p.id==='guest_waiting'), '13:30 arrival', 150000);
const state = async () => await S();
fs.mkdirSync('build/shots',{recursive:true});
const shot = async n => { await sleep(500); await page.screenshot({path:`build/shots/${n}.png`}); };

process.on('uncaughtException', async e => { try { fs.mkdirSync('build/shots',{recursive:true}); await page.screenshot({path:'build/shots/FAIL.png'}); fs.writeFileSync('build/shots/FAIL.json', JSON.stringify(await S(),null,1)); } catch {} console.error('FAILED:', e.message); process.exit(1); });
// ---- boot ----
await page.goto(URL); await page.waitForFunction(()=>true); await sleep(5000);
await page.mouse.click(5,5); await sleep(300);
await key('KeyE'); // Title: focused button (New Game, no save yet)
await until(s=>s.world && s.world.map==='lobby', 'lobby loaded');
await dialogs();                                   // intro text
let s=await state(); assert.equal(s.day,1); assert.equal(s.cash,100);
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
await sleep(2500);   // let the web build sync the save to IndexedDB before reloading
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

// ---- final reload: everything persists, game continues ----
const before = {cash:s.cash, day:s.day, relics:s.relics.length, paid:s.paid_stays.length};
await sleep(2500); await page.reload(); await sleep(5000); await page.mouse.click(5,5); await sleep(300);
await key('KeyE'); await until(s=>s.world && s.world.map, 'reloaded 2');
s=await state();
assert.deepEqual({cash:s.cash, day:s.day, relics:s.relics.length, paid:s.paid_stays.length}, before);
await page.screenshot({path:'build/e2e-final.png'});
console.log('PLAYTHROUGH OK', JSON.stringify(before), 'console errors:', errs);
await browser.close(); srv.close();
process.exit(errs.length?1:0);
