// Phase 5 E2E: Porter's Corridor (retreat, approach, reveal, both choices) and Vivienne's routes
// (friendship-only, dating, once-per-day talk, reload persistence, quest clues via the town).
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve('build/web-test');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8102);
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
// From the Shore, Harbour or square back up to a guest room: door_out until the square, the hotel door, then the room.
async function walkBack(room, roomDoor){
  for(let guard=0; guard<8; guard++){
    const s=await S(); const map=s.world.map;
    if(map===room) return;
    const door = map==='lobby' ? roomDoor : map==='town' ? 'door_hotel' : 'door_out';
    await act(door); await until(x=>x.world.map!==map && x.ui_open===0,'left '+map,30000); await sleep(300);
  }
  throw new Error('could not walk back to '+room);
}
async function load(name){
  if(page) await page.close();
  page = await browser.newPage({ viewport:{width:1280,height:720} });
  page.on('console',m=>{ if(m.type()==='error') errs.push(m.text()); }); page.on('pageerror',e=>errs.push(String(e)));
  await page.goto('http://localhost:8102/?e2e=1'); await sleep(4000); await page.mouse.click(5,5);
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
// ---------- A. Adrian and Morgan with no partner: invitation, date, seasonal date ----------
await load('p5_dating');
await until(x=>x.world.props && x.world.props.length>0,'props');
let st=await S();
const roomOf = who => Object.keys(st.rooms).find(r=>st.rooms[r].stay_id && st.stays[st.rooms[r].stay_id]?.guest===who);
const ra=roomOf('adrian'), rm=roomOf('morgan'); assert(ra && rm,'both staying');
await act('door_101'); await until(x=>x.world.map===ra,'adrian room');
await act('guest_room',[/want a word/, /Yes\./]); st=await until(x=>x.relationships.adrian.route==='dating','adrian accepted',30000);
await act('guest_room',[/evening together/]); st=await until(x=>x.relationships.adrian.ending==='dating','adrian date held',40000);
const a1=st.relationships.adrian.affinity;
await act('guest_room',[/season/i]); st=await until(x=>x.relationships.adrian.dates.length>=1 && x.relationships.adrian.affinity>a1-1,'adrian seasonal date',40000);
assert(st.relationships.adrian.dates.includes('winter_y1'),'winter date recorded');
console.log('Adrian: invitation, date and winter date OK');
await act('door_out'); await until(x=>x.world.map==='lobby','lobby'); await act('door_103'); await until(x=>x.world.map===rm,'morgan room');
await act('guest_room',[/want a word/, /Yes\./]); await until(x=>x.relationships.morgan.route==='dating','morgan accepted',30000);
await act('guest_room',[/evening together/]); st=await until(x=>x.relationships.morgan.ending==='dating','morgan date held',40000);
console.log('Morgan: invitation and date OK');
await load('p5_summer'); await until(x=>x.world.props && x.world.props.length>0,'props');
st=await S(); const rm2=Object.keys(st.rooms).find(r=>st.rooms[r].stay_id && st.stays[st.rooms[r].stay_id]?.guest==='morgan');
await act('door_103'); await until(x=>x.world.map===rm2,'morgan room (summer)');
await act('guest_room',[/want a word/, /Yes\./]); await until(x=>x.relationships.morgan.route==='dating','morgan accepted (summer)',30000);
await act('guest_room',[/evening together/]); await until(x=>x.relationships.morgan.ending==='dating','morgan date (summer)',40000);
await walkBack(rm2, 'door_103');   // since 6c Morgan's date is on the Shore; walk back to her room the real way
await act('guest_room',[/season/i]); st=await until(x=>x.relationships.morgan.dates.includes('summer_y1'),'morgan summer date',40000);
console.log('Morgan: summer date OK');
// ---------- B. Isolde stays ----------
await load('p5_isolde');
await until(x=>x.world.props && x.world.props.some(p=>p.id==='cand_isolde'),'isolde present');
await dialogs(); await act('cand_isolde',[/Ask what she wants/, /those lamps/]);
st=await until(x=>x.relationships.isolde.spirit==='stay','isolde stays',40000);
assert.notEqual(st.relationships.isolde.ending,'remembered');
console.log('Isolde: stays OK');
// ---------- B2. Isolde: spring date, vow, ceremony ----------
await load('p5_vow'); await until(x=>x.world.props && x.world.props.some(p=>p.id==='cand_isolde'),'isolde present (spring)'); await dialogs();
await act('cand_isolde',[/season/i]); st=await until(x=>x.relationships.isolde.dates.includes('spring_y1'),'isolde spring date',40000);
await act('cand_isolde',[/future/i, /vow/i]); st=await until(x=>x.relationships.isolde.commit==='engaged' && x.relationships.isolde.commit_kind==='vow','isolde vow',40000);
console.log('Isolde: spring date and vow OK');
await load('p5_vow2'); await until(x=>x.world.props && x.world.props.some(p=>p.id==='cand_isolde'),'isolde present (ceremony)'); await dialogs();
await act('cand_isolde',[/ceremony/i]); st=await until(x=>x.partner==='isolde','isolde ceremony',60000);
assert.equal(st.relationships.isolde.commit,'committed');
console.log('Isolde: vow ceremony OK');
// ---------- C. The other two legacies ----------
for (const [pref,legacy] of [[/Open the House/,'open'],[/Let It Rest/,'rest']]) {
  await load('p5_endgame');
  await until(x=>x.world.props && x.world.props.length>0,'props');
  await act('door_stair'); await until(x=>x.world.map==='undercroft','undercroft',40000); await dialogs();
  for (let n=1;n<=11;n++){ await act('lamp_'+n); await until(x=>x.endgame.lamps===n,'lamp '+n,30000); }
  await act('hollow',[pref]); st=await until(x=>x.endgame.stage==='done' && x.world.map==='lobby','legacy '+legacy,120000);
  assert.equal(st.endgame.legacy, legacy); console.log('legacy', legacy, 'OK');
}
assert.deepEqual(errs, [], 'console errors: '+errs.join('|'));
console.log('PHASE 5B E2E OK');
await browser.close(); process.exit(0);
