// Check the compressed static host serves a working release build.
import { chromium, firefox, webkit } from 'playwright';
import { spawn } from 'child_process';
import assert from 'assert';

const port = 8104;
const root = process.env.HH_WEB_ROOT || 'build/web-test';
const srv = spawn('python3', ['tools/serve_web.py', '--port', String(port), '--root', root], { stdio: 'ignore' });
const sleep = ms => new Promise(r=>setTimeout(r,ms));
await sleep(500);
const kind = process.env.HH_BROWSER || 'chromium';
const engine = { chromium, firefox, webkit }[kind] || chromium;
const launch = kind === 'chromium'
  ? { executablePath: process.env.CHROMIUM_PATH || '/usr/bin/chromium', args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'] }
  : {};
let b;
try {
  b = await engine.launch(launch);
  const p = await b.newPage({ viewport:{width:1280,height:720} });
  const errors=[]; const enc={};
  p.on('console',m=>{ if(m.type()==='error') errors.push(m.text()); });
  p.on('pageerror',e=>errors.push(String(e)));
  p.on('response', r => {
    const name = new URL(r.url()).pathname;
    if (/\.(wasm|pck|js|html)$/.test(name)) enc[name] = r.headers()['content-encoding'] || '';
  });
  await p.goto(`http://127.0.0.1:${port}/?e2e=1`);
  await p.waitForFunction(()=>window.__hh?.world?.prefs, null, {timeout:60000});
  await sleep(500);
  assert.equal(enc['/index.wasm'], 'gzip', 'wasm served gzip');
  assert.equal(enc['/index.pck'], 'gzip', 'pck served gzip');
  assert.equal(enc['/index.js'], 'gzip', 'loader served gzip');
  await p.keyboard.press('Enter');
  await p.waitForFunction(()=>window.__hh?.world?.map === 'lobby', null, {timeout:60000});
  assert.deepStrictEqual(errors, [], 'no console errors under gzip serving');
  console.log('compressed serving: OK (' + kind + ')', Object.keys(enc).sort().join(' '));
} finally {
  if (b) await b.close();
  srv.kill('SIGTERM');
}
