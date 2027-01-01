import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, mkdir, writeFile, readFile, access, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

async function fixture() {
  const root = await mkdtemp(path.join(tmpdir(), 'hh-firebase-build-'));
  const web = path.join(root, 'web');
  const out = path.join(root, 'public');
  await mkdir(web, { recursive: true });
  await writeFile(path.join(web, 'index.html'), '<!doctype html><html><head><title>HH</title></head><body><script src="index.js"></script></body></html>');
  await writeFile(path.join(web, 'index.js'), 'console.log("game");');
  await writeFile(path.join(web, 'index.wasm'), 'wasm');
  return { root, web, out };
}

function build(web, out, env) {
  return spawnSync(process.execPath, ['tools/build_firebase.mjs', '--web-root', web, '--out', out], {
    encoding: 'utf8',
    env: { ...process.env, HH_FIREBASE_EMULATOR: '0', FIREBASE_API_KEY: '', FIREBASE_PROJECT_ID: '', FIREBASE_AUTH_DOMAIN: '', FIREBASE_APP_ID: '', ...env },
  });
}

test('emulator build publishes only game files plus bundled bridge and callback with explicit emulator config', async () => {
  const f = await fixture();
  try {
    const r = build(f.web, f.out, { HH_FIREBASE_EMULATOR: '1' });
    assert.equal(r.status, 0, r.stderr);
    const html = await readFile(path.join(f.out, 'play/index.html'), 'utf8');
    assert.match(html, /cloud\/runtime-config\.js/);
    assert.match(html, /cloud\/bridge\.js/);
    assert.ok(html.indexOf('runtime-config.js') < html.indexOf('cloud/bridge.js'));
    await access(path.join(f.out, 'play/index.wasm'));
    await access(path.join(f.out, 'play/callback.html'));
    await access(path.join(f.out, 'play/cloud/callback.js'));
    const config = await readFile(path.join(f.out, 'play/cloud/runtime-config.js'), 'utf8');
    assert.match(config, /demo-hollow-hotel/);
    assert.match(config, /127\.0\.0\.1:9099/);
    assert.match(config, /127\.0\.0\.1/);
    const bridge = await readFile(path.join(f.out, 'play/cloud/bridge.js'), 'utf8');
    assert.match(bridge, /sendSignInLinkToEmail/);
  } finally {
    await rm(f.root, { recursive: true, force: true });
  }
});

test('production build refuses missing public Firebase settings and never contains emulator config', async () => {
  const f = await fixture();
  try {
    const missing = build(f.web, f.out, {});
    assert.notEqual(missing.status, 0);
    const ok = build(f.web, f.out, {
      FIREBASE_API_KEY: 'public-api-key',
      FIREBASE_PROJECT_ID: 'hollow-hotel-prod',
      FIREBASE_AUTH_DOMAIN: 'hollow-hotel-prod.firebaseapp.com',
      FIREBASE_APP_ID: '1:123:web:abc',
    });
    assert.equal(ok.status, 0, ok.stderr);
    const config = await readFile(path.join(f.out, 'play/cloud/runtime-config.js'), 'utf8');
    assert.match(config, /hollow-hotel-prod/);
    assert.doesNotMatch(config, /9099|8080|emulator|demo-hollow/);
    const html = await readFile(path.join(f.out, 'play/index.html'), 'utf8');
    assert.doesNotMatch(html, /hh_test/);
  } finally {
    await rm(f.root, { recursive: true, force: true });
  }
});
