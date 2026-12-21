// Style board / look check: opens framed dialogues with portraits over the real lobby at 1x and 2x,
// and verifies the portrait rules (named speaker shows one, narration and objects do not, hidden
// below 400 px of height). Screenshots go to build/shots/looks_*.png for human review.
import { chromium } from 'playwright';
import http from 'http'; import fs from 'fs'; import path from 'path'; import assert from 'assert';
const root = path.resolve('build/web');
const types = { '.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png' };
const srv = http.createServer((q,r)=>{ const u=q.url.split('?')[0]; const f=path.join(root,u==='/'?'index.html':u);
  fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'}); r.end(d);});}).listen(8098);
const content = JSON.parse(fs.readFileSync('data/content.json','utf8'));
const CAST = ['player','vivienne','eleanor','harold_pike','margaret_soames','oswin_tate','clara_dunn','adrian','morgan','isolde','ambrose','lucien','rowan','barista','hettie','beatrice','honora','hollow','pip'];
const sleep = ms => new Promise(r=>setTimeout(r,ms));
const b = await chromium.launch({ executablePath:'/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] });
fs.mkdirSync('build/shots',{recursive:true});
const say = async (p, who, text) => { await p.evaluate(([w,t])=>{ window.__hh_cmd = 'say:'+w+'|'+t; }, [who, text]); await p.waitForFunction(()=>window.__hh && window.__hh.world && window.__hh.world.dialog, null, {timeout:20000}); await sleep(500); };
const close = async p => { await p.keyboard.press('KeyE'); await sleep(500); };
const LINES = [
  ['Vivienne', 'Pencil first, ink later. A door that is not on any floor plan has to be drawn before it can be opened.'],
  ['Eleanor', 'Will you stay and listen? The piano has been waiting a very long time.'],
  ['You', 'The key sticks, then turns. Somewhere below, a house settles.'],
];
for (const [w,h,tag] of [[1280,720,'2x'],[640,360,'1x'],[844,390,'phone'],[1024,768,'tablet']]) {
  const p = await b.newPage({ viewport:{width:w,height:h} });
  const errs = []; p.on('console', m => { if (/SCRIPT ERROR|SHADER ERROR|Parse Error/i.test(m.text())) errs.push(m.text()); }); p.on('pageerror', e => errs.push(e.message));
  await p.goto('http://localhost:8098/?e2e=1'); await sleep(4500);
  await p.mouse.click(w/2,h/2); await p.keyboard.press('KeyE');
  await p.waitForFunction(()=>window.__hh && window.__hh.world && window.__hh.world.map==='lobby', null, {timeout:60000});
  for (let i=0;i<3;i++){ await sleep(600); await p.keyboard.press('KeyE'); }
  await sleep(800);
  for (const [t,x] of [['char_player',0],['char_vivienne',250],['char_eleanor',340]]) if (x) await p.evaluate(([t,x])=>{ window.__hh_cmd = `spawn:${t},${x},230`; }, [t,x]) , await sleep(300);
  await sleep(1500);
  await p.screenshot({path:`build/shots/looks_${tag}_lobby.png`});
  if (tag === '2x') {   // spirits pulse unless "Reduce flashes" is on
    assert((await p.evaluate(()=>window.__hh)).world.spirit_pulse > 0, 'spirit pulses by default');
    await p.evaluate(()=>{ window.__hh_cmd = 'flashes:1'; }); await sleep(600);
    assert.strictEqual((await p.evaluate(()=>window.__hh)).world.spirit_pulse, 0, 'Reduce flashes removes the pulse');
    await p.evaluate(()=>{ window.__hh_cmd = 'flashes:0'; }); await sleep(600);
  }
  for (const [who, text] of LINES) {
    await say(p, who, text);
    const d = (await p.evaluate(()=>window.__hh)).world.dialog;
    const tall = h >= 400;
    assert.strictEqual(d.portrait, tall, `portrait visible=${tall} for ${who} at ${w}x${h}`);
    await p.screenshot({path:`build/shots/looks_${tag}_${who.toLowerCase()}.png`});
    await close(p);
  }
  // narration and an object title never show a portrait
  await say(p, '', 'Just plaster, and the sound of rain.');
  assert.strictEqual((await p.evaluate(()=>window.__hh)).world.dialog.portrait, false, 'narration has no portrait');
  await close(p);
  await say(p, 'Reception desk', 'A brass bell and a rack of keys.');
  assert.strictEqual((await p.evaluate(()=>window.__hh)).world.dialog.portrait, false, 'objects have no portrait');
  await close(p);
  if (tag === '2x') {
    // every named speaker has a 64x64 portrait in the framed box
    for (const [name, id] of Object.entries(content.portraits)) {
      await say(p, name, 'Portrait check for ' + name + '.');
      const d = (await p.evaluate(()=>window.__hh)).world.dialog;
      assert.strictEqual(d.portrait, true, `portrait shown for ${name}`);
      assert.strictEqual(d.portrait_tex, 'portrait_' + id, `portrait for ${name}`);
      if (['Tilly Penn','Harold Pike','Honora Pell','The Hollow','Isolde'].includes(name)) await p.screenshot({path:`build/shots/looks_2x_portrait_${id}.png`});
      await close(p);
    }
    // the whole cast in the lobby (two rows) for a silhouette review at 2x
    await p.evaluate((cast)=>{ window.__hh_cmd = null; }, CAST);
    for (let i = 0; i < CAST.length; i++) {
      const x = 90 + (i % 10) * 50, y = i < 10 ? 150 : 240;
      await p.evaluate(([t,x,y])=>{ window.__hh_cmd = `spawn:char_${t},${x},${y}`; }, [CAST[i], x, y]); await sleep(120);
    }
    await sleep(1800);
    await p.screenshot({path:'build/shots/looks_2x_cast.png'});
    const fps = (await p.evaluate(()=>window.__hh)).fps;
    console.log('fps with the full cast on screen:', fps);
    assert(fps >= 20, 'fps budget with the cast on screen (software GL floor)');
  }
  assert.deepStrictEqual(errs, [], 'no script/shader errors in the console');
  await p.close();
}
// Eleanor in memory_103 (plan 6b): load the prepared night-2 save, walk the mirror beat, check the memory's
// spirit set and screenshot it. Skipped without build/saves/night2.json (see tests/make_save.gd).
if (fs.existsSync('build/saves/night2.json')) {
  const save = fs.readFileSync('build/saves/night2.json','utf8');
  const p = await b.newPage({ viewport:{width:1280,height:720} });
  const errs = []; p.on('console', m => { if (/SCRIPT ERROR|SHADER ERROR|Parse Error/i.test(m.text())) errs.push(m.text()); }); p.on('pageerror', e => errs.push(e.message));
  await p.goto('http://localhost:8098/?e2e=1'); await sleep(4500); await p.mouse.click(640,360);
  await p.evaluate(s=>{ window.__hh_cmd = 'load:'+s; }, save);
  await p.waitForFunction(()=>window.__hh && window.__hh.world && window.__hh.world.map==='room_103' && window.__hh.phase===3, null, {timeout:60000});
  await sleep(500); await p.keyboard.press('KeyE');
  for (let i=0;i<12;i++){
    await sleep(400); const s = await p.evaluate(()=>window.__hh);
    if (s.world.map==='memory_103') break;
    const d = s.world.dialog;
    if (d) { if (d.options.length>1) { const idx = d.options.findIndex(o=>/Turn around/.test(o)); for (let k=0;k<idx;k++) await p.keyboard.press('KeyS'); } await p.keyboard.press('KeyE'); }
  }
  await sleep(2600);
  const s = await p.evaluate(()=>window.__hh);
  assert.strictEqual(s.world.map, 'memory_103', 'the mirror opens the memory');
  assert.deepStrictEqual(s.world.spirits.map(o=>o.tex), ['char_eleanor'], 'exactly one spirit (Eleanor) in memory_103');
  assert.strictEqual(s.world.spirits[0].reveal, 1, 'Eleanor is fully revealed');
  await p.screenshot({path:'build/shots/looks_memory_103_eleanor.png'});
  assert.deepStrictEqual(errs, [], 'no script/shader errors in the memory');
  await p.close();
}
console.log('looks ok (inspect build/shots/looks_*.png)');
await b.close(); srv.close();
