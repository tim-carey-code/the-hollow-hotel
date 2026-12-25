// Firebase cloud-saves browser checks against local Hosting/Auth/Firestore emulators.
// Run through `npm run test:e2e:cloud` after exporting Web Standalone Test.
import { chromium, firefox, webkit } from 'playwright';
import { initializeApp } from 'firebase-admin/app';
import { getAuth as getAdminAuth } from 'firebase-admin/auth';
import { getFirestore as getAdminFirestore, Timestamp } from 'firebase-admin/firestore';
import { randomUUID } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';

const PROJECT = 'demo-hollow-hotel';
const ORIGIN = process.env.HH_CLOUD_ORIGIN || 'http://127.0.0.1:5000';
const FIXTURE = path.resolve('tests/fixtures/save_v5_satchel.json');
const INVALID = path.resolve('build/shots/cloud_invalid.json');
fs.mkdirSync(path.dirname(INVALID), { recursive: true });
fs.writeFileSync(INVALID, '{}');

process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
const adminApp = initializeApp({ projectId: PROJECT }, 'cloud-e2e');
const adminAuth = getAdminAuth(adminApp);
const adminDb = getAdminFirestore(adminApp);

const kind = process.env.HH_BROWSER || 'chromium';
const engine = { chromium, firefox, webkit }[kind] || chromium;
const launch = kind === 'chromium'
  ? { executablePath: process.env.CHROMIUM_PATH || chromium.executablePath(), args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox'] }
  : kind === 'firefox'
    ? { firefoxUserPrefs: {
      'webgl.force-enabled': true,
      'webgl.enable-webgl2': true,
      'webgl.disabled': false,
      'gfx.webrender.software': true,
      'gfx.webrender.all': true,
      'layers.acceleration.force-enabled': true,
    } }
    : {};
const browser = await engine.launch(launch);
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const usedCodes = new Set();

async function waitGodotUserFile(page, key, timeout = 15000) {
  const end = Date.now() + timeout;
  while (Date.now() < end) {
    const present = await page.evaluate(async (wanted) => {
      try {
        const db = await new Promise((resolve, reject) => {
          const req = indexedDB.open('/userfs');
          req.onsuccess = () => resolve(req.result);
          req.onerror = () => reject(req.error);
        });
        try {
          const tx = db.transaction(['FILE_DATA'], 'readonly');
          const store = tx.objectStore('FILE_DATA');
          const value = await new Promise((resolve, reject) => {
            const req = store.get(wanted);
            req.onsuccess = () => resolve(req.result);
            req.onerror = () => reject(req.error);
          });
          return value !== undefined;
        } finally {
          db.close();
        }
      } catch (_) {
        return false;
      }
    }, key);
    if (present) return;
    await sleep(50);
  }
  throw new Error(`timeout waiting for persisted Godot user file ${key}`);
}

async function context(options = {}) {
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 720 }, acceptDownloads: true, ...options });
  return ctx;
}

function watch(page, errors) {
  page.on('pageerror', (e) => errors.push(String(e)));
  page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
}

const S = (page) => page.evaluate(() => window.__hh);
async function until(page, predicate, label, timeout = 30000) {
  const end = Date.now() + timeout;
  let last;
  while (Date.now() < end) {
    last = await S(page);
    if (last && predicate(last)) return last;
    await sleep(50);
  }
  throw new Error(`timeout: ${label} (${JSON.stringify(last && { scene: last.world?.scene, map: last.world?.map, cloud: last.cloud, dialog: last.world?.dialog })}`) ;
}

async function press(page, key, n = 1) {
  for (let i = 0; i < n; i++) {
    await page.keyboard.press(key, { delay: 50 });
    await sleep(100);
  }
}

async function boot(page) {
  await page.goto(`${ORIGIN}/play/?e2e=1`);
  await page.waitForFunction(() => window.__hh?.world?.title?.options, null, { timeout: 60000 });
  await page.waitForFunction(() => window.__hh?.world?.cloud_page === undefined, null, { timeout: 10000 }).catch(() => {});
  await sleep(500);
}

async function titleChoose(page, label) {
  const state = await until(page, (s) => s.world.scene === 'title' && s.world.title.focus >= 0 && s.world.title.options.includes(label), `title ${label}`);
  const index = state.world.title.options.indexOf(label);
  const steps = index - state.world.title.focus;
  await press(page, steps < 0 ? 'ArrowUp' : 'ArrowDown', Math.abs(steps));
  await press(page, 'Enter');
}

async function dialogChoose(page, matcher) {
  const matches = typeof matcher === 'string' ? (label) => label === matcher : matcher;
  const state = await until(page, (s) => s.world.dialog && s.world.dialog.focus >= 0 && s.world.dialog.options.some(matches), 'dialog choice', 60000);
  const options = state.world.dialog.options;
  const target = options.findIndex(matches);
  const steps = (target - state.world.dialog.focus + options.length) % options.length;
  await press(page, 'ArrowDown', steps);
  await press(page, 'Enter');
}

async function panelChoose(page, matcher) {
  const matches = typeof matcher === 'string' ? (label) => label === matcher : matcher;
  const state = await until(page, (s) => s.world.cloud_page && s.world.cloud_page.focus >= 0 && s.world.cloud_page.buttons.some(matches), 'panel choice', 30000);
  const pageState = state.world.cloud_page;
  const target = pageState.buttons.findIndex(matches);
  if (target > pageState.focus) await press(page, 'ArrowDown', target - pageState.focus);
  else if (target < pageState.focus) await press(page, 'ArrowUp', pageState.focus - target);
  await press(page, 'Enter');
}

async function openCloudPanel(page) {
  await titleChoose(page, 'Cloud Saves');
  await until(page, (s) => s.world.cloud_page, 'cloud panel opens');
}

async function openCloudFromPause(page) {
  await until(page, (s) => s.world.dialog?.options?.includes('Cloud Saves'), 'pause menu with Cloud Saves');
  await dialogChoose(page, 'Cloud Saves');
  await until(page, (s) => s.world.cloud_page, 'cloud panel opens from pause');
}

async function closePanel(page) {
  await press(page, 'Escape');
  await until(page, (s) => !s.world.cloud_page, 'cloud panel closes');
}

async function closePause(page) {
  await until(page, (s) => s.world.dialog?.options?.includes('Resume'), 'pause menu ready to close');
  await press(page, 'Escape');
  await until(page, (s) => !s.world.dialog, 'pause menu closes');
}

async function latestOob(email) {
  for (let i = 0; i < 100; i++) {
    const response = await fetch(`http://127.0.0.1:9099/emulator/v1/projects/${PROJECT}/oobCodes`);
    const body = await response.json();
    const matches = (body.oobCodes || []).filter((x) => x.email === email && x.requestType === 'EMAIL_SIGNIN' && !usedCodes.has(x.oobCode));
    if (matches.length) {
      const oob = matches[matches.length - 1];
      usedCodes.add(oob.oobCode);
      return oob;
    }
    await sleep(100);
  }
  throw new Error('sign-in link was not captured by the Auth emulator');
}

function callbackLink(oob) {
  return `${ORIGIN}/play/callback.html?mode=signIn&oobCode=${encodeURIComponent(oob.oobCode)}&apiKey=demo-api-key&lang=en`;
}

async function sendAuthLinkViaEmulator(email) {
  const r = await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=demo-api-key', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ requestType: 'EMAIL_SIGNIN', email, continueUrl: `${ORIGIN}/play/callback.html` }),
  });
  if (!r.ok) throw new Error('emulator sendOobCode failed: ' + r.status);
  return latestOob(email);
}

async function sendLinkFromPanel(page, email) {
  await until(page, (s) => s.world.cloud_page?.email_focused === true, 'email field focused');
  await page.keyboard.type(email, { delay: 10 });
  await press(page, 'Enter');
  await until(page, (s) => s.world.cloud_page?.status?.includes('Check your email') || s.cloud?.notice?.includes('Check your email'), 'link request acknowledged');
  return latestOob(email);
}

async function finishCallback(page, oob, email) {
  await page.goto(callbackLink(oob));
  await page.waitForSelector('#email');
  assert.doesNotMatch(page.url(), /oobCode/, 'callback scrubs one-time code from address bar');
  await page.fill('#email', email);
  await page.click('#submit');
  await page.waitForURL(`${ORIGIN}/play/`, { timeout: 30000 });
}

async function adminCloudDoc(uid) {
  const snap = await adminDb.doc(`cloudSaves/${uid}`).get();
  assert.equal(snap.exists, true, 'cloud save exists');
  return snap.data();
}

async function adminSetDay(uid, day, cash) {
  const ref = adminDb.doc(`cloudSaves/${uid}`);
  const snap = await ref.get();
  const current = snap.data();
  const payload = JSON.parse(current.payload);
  payload.day = day;
  payload.cash = cash;
  const next = {
    format: 1,
    revision: current.revision + 1,
    writeId: randomUUID(),
    payload: JSON.stringify(payload),
    updatedAt: Timestamp.now(),
    previous: { revision: current.revision, payload: current.payload, updatedAt: current.updatedAt },
  };
  await ref.set(next);
  return next;
}

async function pickFileFromPause(page, file) {
  const chooserPromise = page.waitForEvent('filechooser', { timeout: 15000 });
  await dialogChoose(page, 'Import save file');
  const chooser = await chooserPromise;
  await chooser.setFiles(file);
}

async function toggleClockSpeed(page) {
  const state = await until(page, (s) => s.world.dialog?.options?.some((x) => x.startsWith('Clock speed:')), 'clock speed option');
  await dialogChoose(page, (label) => label.startsWith('Clock speed:'));
  return state.world.dialog.options.find((x) => x.startsWith('Clock speed:'));
}

const email = `cloud-e2e-${Date.now()}@example.test`;
const user = await adminAuth.createUser({ email, emailVerified: false });
await adminDb.doc(`pilotAccess/${user.uid}`).set({ enabled: true });
let ctxA;
let ctxC;
try {
  // A. Signed-out JSON import creates a normal guest save on this device.
  ctxA = await context();
  const a = await ctxA.newPage();
  const errorsA = [];
  watch(a, errorsA);
  await boot(a);
  let s = await until(a, (x) => x.cloud?.enabled === true && x.world.title.options.includes('Import Save File'), 'cloud title');
  assert.equal(s.cloud.signed_in, false);
  const guestChooser = a.waitForEvent('filechooser', { timeout: 15000 });
  await titleChoose(a, 'Import Save File');
  await (await guestChooser).setFiles(FIXTURE);
  s = await until(a, (x) => x.world.scene === 'hotel' && x.world.map === 'lobby' && x.ui_open === 0 && x.world.dialog === undefined, 'guest import loads', 60000);
  assert.equal(s.day, 1);
  assert.equal(s.flags.seen_seafront, true);
  assert.equal(s.satchel.sea_glass, 3);
  assert.equal(s.cloud.signed_in, false, 'import does not sign in');
  await waitGodotUserFile(a, '/userfs/godot/app_userdata/The Hollow Hotel/saves/slot1.json');

  // Reload back to title: guest progress lives in the normal device store.
  await a.reload();
  await a.waitForFunction(() => window.__hh?.world?.title?.options, null, { timeout: 60000 });
  s = await until(a, (x) => x.world.title.options.includes('Continue') && x.cloud?.signed_in === false, 'guest continue at title');
  assert.equal(s.save_count, 0, 'import did not upload to a cloud account');
  await openCloudPanel(a);
  assert.equal((await S(a)).world.cloud_page.state, 'guest');

  // Email link is completed in another tab (same browser context). The original panel
  // should observe the signed-in identity when it regains visibility.
  const oobA = await sendLinkFromPanel(a, email);
  const callbackA = await ctxA.newPage();
  await finishCallback(callbackA, oobA, email);
  await callbackA.close();
  await a.bringToFront();
  s = await until(a, (x) => x.cloud.signed_in === true && x.cloud.lock_ok === true && ['empty', 'ready'].includes(x.cloud.phase), 'original tab adopts sign-in', 60000);
  assert.equal(s.cloud.email, email);
  await until(a, (x) => x.world.cloud_page?.buttons?.some((b) => b.startsWith('Upload this device\'s save')), 'guest upload offered on empty cloud');
  const uploadLabel = (await S(a)).world.cloud_page.buttons.find((b) => b.startsWith('Upload this device\'s save'));
  assert.match(uploadLabel, /Day 1/);
  await panelChoose(a, (b) => b.startsWith('Upload this device\'s save'));
  s = await until(a, (x) => x.cloud.status === 'synced' && x.cloud.revision === 1 && x.cloud.cloud_day === 1 && x.cloud.pending === false, 'explicit upload acknowledged', 30000);
  let doc = await adminCloudDoc(user.uid);
  assert.equal(doc.revision, 1);
  assert.equal(JSON.parse(doc.payload).flags.seen_seafront, true);
  assert.equal(JSON.parse(doc.payload).version, 6, 'v5 import migrates before upload');

  // Same-device Continue uses the account snapshot after the panel closes.
  await closePanel(a);
  await until(a, (x) => x.world.scene === 'title' && x.world.title.options.includes('Continue') && x.cloud.signed_in, 'title offers cloud Continue');
  await titleChoose(a, 'New Game');
  const replace = await until(a, (x) => x.world.dialog?.speaker === 'Replace cloud save?' && x.world.dialog.options.includes('Replace cloud save'), 'signed-in New Game asks before replacing cloud progress');
  assert.match(replace.world.dialog.text, /Day 1/);
  await press(a, 'Enter'); // default focus is Cancel
  await until(a, (x) => !x.world.dialog && x.ui_open === 0 && x.world.title.options[x.world.title.focus] === 'New Game', 'cancelled New Game leaves cloud save alone');
  await titleChoose(a, 'Continue');
  s = await until(a, (x) => x.world.scene === 'hotel' && x.world.map === 'lobby' && x.ui_open === 0 && x.world.dialog === undefined, 'cloud Continue loads room', 60000);
  assert.equal(s.day, 1);
  assert.equal(s.minute, 420);
  assert.equal(s.flags.seen_seafront, true);
  assert.equal(s.satchel.sea_glass, 3);
  console.log('A: import -> email sign-in -> explicit upload -> Continue');

  // B. Conflict: remote changes while local checkpoint waits. Saving the local change
  // produces a write against revision 1 after the other device advances to revision 2.
  await press(a, 'Escape');
  const beforeClock = await toggleClockSpeed(a);
  await until(a, (x) => x.cloud.pending === true && x.cloud.revision === 1, 'local checkpoint queued while pause menu open');
  await adminSetDay(user.uid, 4, 222);
  await until(a, (x) => x.cloud.phase === 'conflict', 'first write reports conflict', 20000);
  await openCloudFromPause(a);
  let panel = await until(a, (x) => x.world.cloud_page?.state === 'conflict' && x.world.cloud_page.buttons.some((b) => b.startsWith('Use cloud save (Day 4)')), 'conflict dialog shows both saves');
  assert.ok(panel.world.cloud_page.buttons.some((b) => b.includes('Keep this device\'s save (Day 1)')));
  assert.match(panel.world.cloud_page.info, /Cloud save: Day 4/);
  assert.match(panel.world.cloud_page.info, /This device: Day 1/);

  // Competing device changes again while the dialog is already open.
  await adminSetDay(user.uid, 5, 333);
  await panelChoose(a, (b) => b.startsWith('Use cloud save'));
  panel = await until(a, (x) => x.world.cloud_page?.status?.includes('changed again') && x.world.cloud_page.buttons.some((b) => b.startsWith('Use cloud save (Day 5)')), 're-read detects competing update');
  const focusedAfterRefresh = panel.world.cloud_page.buttons[panel.world.cloud_page.focus];
  assert.ok(focusedAfterRefresh && focusedAfterRefresh.startsWith('Use cloud save (Day 5)'), 'conflict refresh preserves focus on Use cloud save');
  await panelChoose(a, (b) => b.startsWith('Use cloud save (Day 5)'));
  s = await until(a, (x) => x.world.scene === 'title' && x.ui_open === 0 && x.cloud.phase === 'ready' && x.cloud.revision === 3, 'choosing cloud returns to title', 30000);
  await press(a, 'Enter');
  s = await until(a, (x) => x.world.scene === 'hotel' && x.world.map === 'lobby' && x.day === 5 && x.cash === 333 && x.ui_open === 0 && x.world.dialog === undefined, 'cloud copy Day 5 loads', 60000);
  assert.equal(s.flags.seen_seafront, true);
  console.log('B: conflict, competing update re-read, and Use cloud save');

  // C. Another local change conflicts; keeping the device copy uploads it as a new revision.
  await sleep(900); // map-entry fade must release Escape
  const baseC = (await until(a, (x) => x.cloud.status === 'synced' && x.cloud.pending === false, 'Day 5 save settled')).cloud.revision;
  await press(a, 'Escape');
  await toggleClockSpeed(a);
  await until(a, (x) => x.cloud.pending === true && x.cloud.revision === baseC, 'second local checkpoint queued');
  await adminSetDay(user.uid, 6, 444);
  await until(a, (x) => x.cloud.phase === 'conflict', 'second conflict', 20000);
  await openCloudFromPause(a);
  await until(a, (x) => x.world.cloud_page?.state === 'conflict' && x.world.cloud_page.buttons.some((b) => b.includes('Keep this device\'s save (Day 5)')) && x.world.cloud_page.buttons.some((b) => b.startsWith('Use cloud save (Day 6)')), 'second conflict shows Day 5 vs 6');
  await panelChoose(a, (b) => b.startsWith('Keep this device\'s save'));
  s = await until(a, (x) => x.cloud.status === 'synced' && x.cloud.revision === baseC + 2 && x.cloud.cloud_day === 5 && x.cloud.pending === false, 'Keep device acknowledged as next revision', 30000);
  doc = await adminCloudDoc(user.uid);
  assert.equal(doc.revision, baseC + 2);
  assert.equal(JSON.parse(doc.payload).day, 5);
  assert.equal(JSON.parse(doc.payload).cash, 333);
  await closePanel(a);
  await closePause(a);
  console.log('C: Keep this device save');

  // D. Temporary offline failure: queue remains durable on the device and retries safely.
  await ctxA.setOffline(true);
  await press(a, 'Escape');
  await toggleClockSpeed(a);
  s = await until(a, (x) => x.cloud.pending === true && x.cloud.pending_durable === true, 'offline checkpoint stored on device', 20000);
  await sleep(2500);
  s = await until(a, (x) => x.cloud.status === 'pending_durable' && x.cloud.pending === true, 'pending remains visibly device-only offline');
  await ctxA.setOffline(false);
  await sleep(300);
  await a.bringToFront();
  s = await until(a, (x) => x.cloud.status === 'synced' && x.cloud.pending === false && x.cloud.revision >= baseC + 3, 'retry syncs after reconnect', 60000);
  await closePause(a);
  console.log('D: offline device copy and retry');

  // Q. A changed snapshot followed by Save and quit must not falsely claim that
  // nothing is stored on the device while the async cache acknowledgement is pending.
  const beforeQuitDoc = JSON.parse((await adminCloudDoc(user.uid)).payload);
  const beforeQuitRev = (await adminCloudDoc(user.uid)).revision;
  const posBefore = (await S(a)).world.player[0];
  await a.keyboard.down('KeyD');
  await sleep(350);
  await a.keyboard.up('KeyD');
  await until(a, (x) => x.world.scene === 'hotel' && x.world.player[0] > posBefore + 5, 'player moved before quit');
  await press(a, 'Escape');
  await dialogChoose(a, 'Quit to title');
  await until(a, (x) => x.world.dialog?.options?.includes('Save and quit'), 'quit confirmation');
  await dialogChoose(a, 'Save and quit');
  const quitOutcome = await until(a, (x) => x.world.scene === 'title' || x.world.dialog?.speaker === 'Not synced yet', 'Save and quit reaches title', 20000);
  if (quitOutcome.world.dialog?.speaker === 'Not synced yet') {
    throw new Error('BUG REPRODUCED: Save and quit showed the false "Not synced yet" warning');
  }
  s = await until(a, (x) => x.world.scene === 'title' && x.cloud.status === 'synced' && x.cloud.pending === false && x.cloud.revision > beforeQuitRev, 'quit snapshot syncs from title', 30000);
  const afterQuitDoc = JSON.parse((await adminCloudDoc(user.uid)).payload);
  assert.notEqual(afterQuitDoc.location.x, beforeQuitDoc.location.x, 'Save and quit persisted the changed player location');
  console.log('Q: Save and quit persists changed progress without a false warning');

  // E. Fresh browser context with empty site storage: sign in there and resume.
  ctxC = await context();
  await ctxC.addInitScript(() => {
    const originalOpen = IDBFactory.prototype.open;
    IDBFactory.prototype.open = function cloudCacheBlocked(name, ...args) {
      if (name === 'hh-cloud-v1') throw new DOMException('cloud cache blocked for test', 'UnknownError');
      return originalOpen.call(this, name, ...args);
    };
  });
  const c = await ctxC.newPage();
  const errorsC = [];
  watch(c, errorsC);
  await boot(c);
  await until(c, (x) => x.cloud.enabled && x.cloud.signed_in === false && x.world.title.options.includes('Continue') === false, 'fresh storage guest title');
  await openCloudPanel(c);
  const oobC = await sendLinkFromPanel(c, email);
  // Complete the link in the same tab; the callback redirects into a fresh title.
  await finishCallback(c, oobC, email);
  // The real callback redirects to /play/; reattach the test-only debug flag for observation.
  await c.goto(`${ORIGIN}/play/?e2e=1`);
  await c.waitForFunction(() => window.__hh?.world?.title?.options, null, { timeout: 60000 });
  s = await until(c, (x) => x.cloud.signed_in === true && x.cloud.lock_ok === true && x.cloud.status === 'synced' && x.world.title.options.includes('Continue'), 'fresh device restores cloud status', 60000);
  assert.equal(s.cloud.cloud_day, 5);
  const blocked = await c.evaluate(() => { try { indexedDB.open('hh-cloud-v1'); return false; } catch (_) { return true; } });
  assert.equal(blocked, true, 'cloud cache unavailable in this context');
  await press(c, 'Enter');
  s = await until(c, (x) => x.world.scene === 'hotel' && x.world.map === 'lobby' && x.day === 5 && x.cash === 333 && x.ui_open === 0 && x.world.dialog === undefined, 'fresh device Continue restores progress', 60000);
  assert.equal(s.flags.seen_seafront, true);
  console.log('E: fresh browser + empty storage + unavailable cloud cache still restores');

  // F. Signed-in import: invalid file, cancel, then explicit replacement.
  let revision = (await adminCloudDoc(user.uid)).revision;
  await press(c, 'Escape');
  await pickFileFromPause(c, INVALID);
  await until(c, (x) => x.world.toast === 'That file is not a valid Hollow Hotel save.', 'invalid signed-in import feedback');
  assert.equal((await adminCloudDoc(user.uid)).revision, revision);
  await press(c, 'Escape');
  await pickFileFromPause(c, FIXTURE);
  let confirm = await until(c, (x) => x.world.dialog?.speaker === 'Use imported save?' && x.world.dialog.options.includes('Replace cloud save'), 'signed-in import asks before replacement');
  assert.match(confirm.world.dialog.text, /Day 1/);
  assert.match(confirm.world.dialog.text, /Day 5/);
  await press(c, 'Enter'); // default focus is Cancel
  await until(c, (x) => !x.world.dialog && x.day === 5 && x.cash === 333, 'cancelled imported save leaves progress alone');
  assert.equal((await adminCloudDoc(user.uid)).revision, revision);

  await press(c, 'Escape');
  await pickFileFromPause(c, FIXTURE);
  await until(c, (x) => x.world.dialog?.speaker === 'Use imported save?', 'import confirmation reopened');
  await press(c, 'ArrowUp'); // Cancel -> Replace cloud save
  await press(c, 'Enter');
  s = await until(c, (x) => x.world.scene === 'hotel' && x.day === 1 && x.cash === 100 && x.flags?.seen_seafront === true && x.satchel?.sea_glass === 3 && x.ui_open === 0 && x.world.dialog === undefined, 'confirmed import becomes active cloud run', 60000);
  s = await until(c, (x) => x.cloud.status === 'synced' && x.cloud.pending === false && x.cloud.revision >= revision + 1 && x.cloud.cloud_day === 1, 'import uploaded as next revision', 30000);
  const importedRevision = s.cloud.revision;
  doc = await adminCloudDoc(user.uid);
  assert.equal(doc.revision, importedRevision);
  assert.ok(doc.revision > revision);
  assert.equal(JSON.parse(doc.payload).day, 1);
  assert.equal(JSON.parse(doc.payload).satchel.sea_glass, 3);

  // G. Clean sign-out returns the panel to guest without touching the cloud slot.
  await press(c, 'Escape');
  await openCloudFromPause(c);
  await until(c, (x) => x.world.cloud_page?.buttons?.includes('Sign out'), 'signed-in panel offers sign out');
  await panelChoose(c, 'Sign out');
  s = await until(c, (x) => x.cloud.signed_in === false && x.world.cloud_page?.state === 'guest', 'sign out returns to guest');
  assert.equal(s.world.cloud_page.buttons.includes('Send sign-in link'), true);
  await closePanel(c);
  await closePause(c);
  console.log('F/G: signed-in import confirmation and clean sign-out');

  // H. Signing out and back into the same account must reattach the active Hotel run.
  const beforeReattachDoc = await adminCloudDoc(user.uid);
  const beforeReattachPayload = JSON.parse(beforeReattachDoc.payload);
  const reattachRev = beforeReattachDoc.revision;
  await press(c, 'Escape');
  await openCloudFromPause(c);
  await until(c, (x) => x.world.cloud_page?.state === 'guest', 'signed-out panel inside an active cloud run');
  const oobR = await sendAuthLinkViaEmulator(email);
  const callbackR = await ctxC.newPage();
  await finishCallback(callbackR, oobR, email);
  await callbackR.close();
  await c.bringToFront();
  s = await until(c, (x) => x.cloud.signed_in === true && x.cloud.lock_ok === true && x.cloud.phase === 'ready' && x.cloud.run_active === true, 'same-account sign-in reattaches active run', 60000);
  await closePanel(c);
  await closePause(c);
  const posH = (await S(c)).world.player[0];
  await c.keyboard.down('KeyD');
  await sleep(350);
  await c.keyboard.up('KeyD');
  await until(c, (x) => x.world.scene === 'hotel' && x.world.player[0] > posH + 5, 'player moved after same-account reattach');
  await press(c, 'Escape');
  await dialogChoose(c, 'Quit to title');
  const hOutcome = await until(c, (x) => x.world.dialog?.options?.includes('Save and quit') || x.world.dialog?.speaker === 'Cloud account changed', 'reattached cloud run can quit to title');
  assert.notEqual(hOutcome.world.dialog?.speaker, 'Cloud account changed', 'reattached run must not open the account-changed escape dialog');
  await dialogChoose(c, 'Save and quit');
  s = await until(c, (x) => x.world.scene === 'title' && x.cloud.status === 'synced' && x.cloud.pending === false && x.cloud.revision > reattachRev, 'reattached run saves and quits', 30000);
  const afterReattachDoc = JSON.parse((await adminCloudDoc(user.uid)).payload);
  assert.notEqual(afterReattachDoc.location.x, beforeReattachPayload.location.x, 'same-account reattach persisted post-sign-in progress');
  console.log('H: same-account sign-out/sign-in reattaches the active cloud run');

  // I. Signing in during an active guest Hotel run and uploading must bind future saves to cloud.
  await openCloudPanel(c);
  await until(c, (x) => x.world.cloud_page?.buttons?.includes('Sign out'), 'title panel offers sign out');
  await panelChoose(c, 'Sign out');
  await until(c, (x) => x.cloud.signed_in === false && x.world.cloud_page?.state === 'guest', 'title sign-out returns to guest');
  await closePanel(c);
  await until(c, (x) => x.world.scene === 'title' && x.cloud.enabled && x.cloud.signed_in === false, 'signed-out title ready for guest import');
  const guestChooser2 = c.waitForEvent('filechooser', { timeout: 15000 });
  await titleChoose(c, 'Import Save File');
  await (await guestChooser2).setFiles(FIXTURE);
  s = await until(c, (x) => x.world.scene === 'hotel' && x.world.map === 'lobby' && x.day === 1 && x.cash === 100 && x.ui_open === 0 && x.world.dialog === undefined, 'guest Hotel run before upload', 60000);
  await sleep(900);
  await press(c, 'Escape');
  await openCloudFromPause(c);
  const oobI = await sendAuthLinkViaEmulator(email);
  const callbackI = await ctxC.newPage();
  await finishCallback(callbackI, oobI, email);
  await callbackI.close();
  await c.bringToFront();
  await until(c, (x) => x.cloud.signed_in === true && x.cloud.lock_ok === true && x.cloud.phase === 'ready', 'guest run signed in for upload', 60000);
  const beforeUploadRev = (await adminCloudDoc(user.uid)).revision;
  await panelChoose(c, (b) => b.startsWith('Replace cloud save with this device') || b.startsWith("Upload this device's save"));
  s = await until(c, (x) => x.cloud.status === 'synced' && x.cloud.pending === false && x.cloud.revision > beforeUploadRev, 'guest run upload acknowledged', 30000);
  const uploadedDoc = JSON.parse((await adminCloudDoc(user.uid)).payload);
  await closePanel(c);
  await closePause(c);
  const posI = (await S(c)).world.player[0];
  await c.keyboard.down('KeyD');
  await sleep(350);
  await c.keyboard.up('KeyD');
  await until(c, (x) => x.world.scene === 'hotel' && x.world.player[0] > posI + 5, 'player moved after guest upload');
  await press(c, 'Escape');
  await dialogChoose(c, 'Quit to title');
  await until(c, (x) => x.world.dialog?.options?.includes('Save and quit'), 'guest upload run quit confirmation');
  await dialogChoose(c, 'Save and quit');
  s = await until(c, (x) => x.world.scene === 'title' && x.cloud.status === 'synced' && x.cloud.pending === false && x.cloud.revision > beforeUploadRev + 1, 'guest upload run saves later progress to cloud', 30000);
  const afterUploadDoc = JSON.parse((await adminCloudDoc(user.uid)).payload);
  assert.notEqual(afterUploadDoc.location.x, uploadedDoc.location.x, 'post-upload progress went to cloud after guest-run upload');
  console.log('I: guest-run upload binds later cloud saves to the account');

  const benign = (e) => e.includes('WebGL') || e.includes('ERR_INTERNET_DISCONNECTED')
    || e.includes('Cross-Origin Request Blocked') // Firefox reports aborted fetches this way during the deliberate offline step.
    || e.includes('InvalidStateError: Navigated away from page') // Firefox aborts an in-flight IndexedDB/Firebase operation during intentional page navigation.
    || e.includes('Beacon API cannot load') || e.includes('WebKit encountered an internal error'); // WebKit logs Firestore terminate-beacon failures when tests intentionally close the page.
  assert.deepEqual(errorsA.filter((e) => !benign(e)), [], 'no browser errors in original device');
  assert.deepEqual(errorsC.filter((e) => !benign(e)), [], 'no browser errors in fresh device');
  console.log(`cloud_saves: all OK (${kind})`);
} finally {
  if (ctxA) await ctxA.close().catch(() => {});
  if (ctxC) await ctxC.close().catch(() => {});
  await browser.close();
  await adminDb.doc(`cloudSaves/${user.uid}`).delete().catch(() => {});
  await adminDb.doc(`pilotAccess/${user.uid}`).delete().catch(() => {});
  await adminAuth.deleteUser(user.uid).catch(() => {});
}
