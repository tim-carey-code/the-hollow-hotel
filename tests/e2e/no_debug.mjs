// Production/non-test exports must never expose the E2E state/command bridge,
// even when the URL contains ?e2e=1.
import { chromium, firefox, webkit } from 'playwright';
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';

const root = path.resolve(process.env.HH_WEB_ROOT || 'build/web');
const urlPath = process.env.HH_URL_PATH || '/';
const kind = process.env.HH_BROWSER || 'chromium';
const engine = { chromium, firefox, webkit }[kind] || chromium;
const types = {
  '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream', '.png': 'image/png', '.json': 'application/json',
};
const server = http.createServer((req, res) => {
  let pathname = decodeURIComponent(req.url.split('?')[0]);
  if (pathname.endsWith('/')) pathname += 'index.html';
  const file = path.join(root, pathname);
  if (!file.startsWith(root)) { res.writeHead(403); res.end(); return; }
  fs.readFile(file, (err, data) => {
    if (err) { res.writeHead(404); res.end(); return; }
    res.writeHead(200, { 'content-type': types[path.extname(file)] || 'application/octet-stream' });
    res.end(data);
  });
});
await new Promise((resolve) => server.listen(8111, '127.0.0.1', resolve));

const browser = await engine.launch(kind === 'chromium'
  ? { executablePath: process.env.CHROMIUM_PATH || chromium.executablePath(), args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox'] }
  : {});
try {
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
  await page.addInitScript(() => { window.__hh_cmd = 'block_saves:1'; });
  await page.goto(`http://127.0.0.1:8111${urlPath}?e2e=1`);
  await page.waitForSelector('canvas', { timeout: 60000 });
  await new Promise((resolve) => setTimeout(resolve, 8000));
  const exposed = await page.evaluate(() => ({
    state: typeof window.__hh,
    commandLeft: window.__hh_cmd,
  }));
  assert.equal(exposed.state, 'undefined', 'production export must not expose window.__hh');
  assert.equal(exposed.commandLeft, 'block_saves:1', 'production export must not consume test commands');
  console.log(`no_debug: OK (${kind}, ${path.basename(root)})`);
} finally {
  await browser.close();
  server.close();
}
