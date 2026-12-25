#!/usr/bin/env node
// Publish the Godot web export and bundled Firebase bridge under /play/.
// Production settings come only from build-time public Firebase configuration.
import { cp, mkdir, readFile, readdir, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { build } from 'esbuild';

function arg(name, fallback) {
  const at = process.argv.indexOf(name);
  return at >= 0 && process.argv[at + 1] ? process.argv[at + 1] : fallback;
}

const webRoot = path.resolve(arg('--web-root', 'build/web-cloud'));
const emulator = process.env.HH_FIREBASE_EMULATOR === '1';
const outRoot = path.resolve(arg('--out', emulator ? 'build/firebase-emulator' : 'build/firebase-public'));
if (emulator && outRoot === path.resolve('build/firebase-public')) {
  throw new Error('The production Hosting directory cannot contain an emulator build.');
}

async function configuration() {
  if (emulator) {
    return {
      projectId: 'demo-hollow-hotel',
      apiKey: 'demo-api-key',
      authDomain: '127.0.0.1',
      appId: '1:1234567890:web:demo',
      emulator: {
        authUrl: 'http://127.0.0.1:9099',
        firestoreHost: '127.0.0.1',
        firestorePort: 8080,
      },
    };
  }
  const required = ['FIREBASE_API_KEY', 'FIREBASE_PROJECT_ID', 'FIREBASE_AUTH_DOMAIN', 'FIREBASE_APP_ID'];
  const missing = required.filter((key) => !process.env[key]);
  if (missing.length) throw new Error(`Missing public Firebase build settings: ${missing.join(', ')}`);
  const config = {
    apiKey: process.env.FIREBASE_API_KEY,
    authDomain: process.env.FIREBASE_AUTH_DOMAIN,
    projectId: process.env.FIREBASE_PROJECT_ID,
    appId: process.env.FIREBASE_APP_ID,
  };
  if (process.env.FIREBASE_STORAGE_BUCKET) config.storageBucket = process.env.FIREBASE_STORAGE_BUCKET;
  if (process.env.FIREBASE_MESSAGING_SENDER_ID) config.messagingSenderId = process.env.FIREBASE_MESSAGING_SENDER_ID;
  return config;
}

const config = await configuration();
const sourceHtml = await readFile(path.join(webRoot, 'index.html'), 'utf8');
if (!sourceHtml.includes('</head>')) throw new Error('Godot web export has no closing head tag.');

await mkdir(path.join(outRoot, 'play', 'cloud'), { recursive: true });
for (const entry of await readdir(webRoot, { withFileTypes: true })) {
  if (entry.isFile() && /^index(?:\.[\w-]+)*\.(?:html|js|png|pck|wasm)$/.test(entry.name)) {
    await cp(path.join(webRoot, entry.name), path.join(outRoot, 'play', entry.name));
  }
}
if (emulator && outRoot === path.resolve('build/firebase-emulator')) {
  const local = JSON.parse(await readFile('firebase.json', 'utf8'));
  local.hosting.public = 'build/firebase-emulator';
  await writeFile('.firebase-emulator.json', JSON.stringify(local));
}

const shared = {
  entryPoints: [],
  bundle: true,
  format: 'iife',
  platform: 'browser',
  target: ['es2020'],
  sourcemap: false,
  legalComments: 'none',
  logLevel: 'error',
};
await build({
  ...shared,
  entryPoints: ['web/cloud/bridge.mjs'],
  outfile: path.join(outRoot, 'play', 'cloud', 'bridge.js'),
});
await build({
  ...shared,
  entryPoints: ['web/cloud/callback.mjs'],
  outfile: path.join(outRoot, 'play', 'cloud', 'callback.js'),
});

const runtime = `window.HH_FIREBASE_CONFIG = ${JSON.stringify(config, null, 2)};\n`;
await writeFile(path.join(outRoot, 'play', 'cloud', 'runtime-config.js'), runtime);
await cp('web/cloud/callback.html', path.join(outRoot, 'play', 'callback.html'));

const injected = sourceHtml.replace(
  '</head>',
  '<script src="cloud/runtime-config.js"></script>\n<script src="cloud/bridge.js"></script>\n</head>',
);
await writeFile(path.join(outRoot, 'play', 'index.html'), injected);
console.log(`Published Firebase web build to ${outRoot} (${emulator ? 'emulator' : 'production'} config)`);
