import test from 'node:test';
import assert from 'node:assert/strict';
import { chromium } from 'playwright';
import { initializeApp } from 'firebase-admin/app';
import { getAuth as getAdminAuth } from 'firebase-admin/auth';
import { getFirestore as getAdminFirestore } from 'firebase-admin/firestore';

const PROJECT = 'demo-hollow-hotel';
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
const adminApp = initializeApp({ projectId: PROJECT }, 'emulator-test');
const adminAuth = getAdminAuth(adminApp);
const adminDb = getAdminFirestore(adminApp);
const ORIGIN = 'http://127.0.0.1:5000';
const BROWSER = process.env.CHROMIUM_PATH || chromium.executablePath();

let browser;
test.before(async () => {
  browser = await chromium.launch({
    executablePath: BROWSER,
    args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox'],
  });
});
test.after(async () => { await browser.close(); });

async function call(page, action, args = {}) {
  const id = Math.floor(Math.random() * 1e9);
  await page.evaluate(([i, a, b]) => {
    window.HHCloud.dispatchPayload(JSON.stringify({ id: i, action: a, args: b }));
  }, [id, action, args]);
  return page.evaluate(async (wanted) => {
    const end = Date.now() + 10000;
    while (Date.now() < end) {
      const events = JSON.parse(window.HHCloud.poll());
      const hit = events.find((e) => e.id === wanted);
      if (hit) return hit;
      await new Promise((resolve) => setTimeout(resolve, 25));
    }
    throw new Error('cloud bridge timeout');
  }, id);
}

async function waitOob(email) {
  for (let i = 0; i < 100; i++) {
    const response = await fetch(`http://127.0.0.1:9099/emulator/v1/projects/${PROJECT}/oobCodes`);
    const body = await response.json();
    const found = (body.oobCodes || []).find((x) => x.email === email && x.requestType === 'EMAIL_SIGNIN');
    if (found) return found;
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('no sign-in email captured');
}

test('email link opened in a fresh context verifies identity, then protected slot actions obey pilot rules', async () => {
  const email = `alice-${Date.now()}@example.test`;
  const user = await adminAuth.createUser({ email, emailVerified: false });
  await adminDb.doc(`pilotAccess/${user.uid}`).set({ enabled: true });
  try {
    const sendCtx = await browser.newContext();
    const sendPage = await sendCtx.newPage();
    const logs = [];
    sendPage.on('console', (m) => logs.push(m.text()));
    await sendPage.goto(`${ORIGIN}/play/`);
    await sendPage.waitForFunction(() => window.HHCloud);
    let event = await call(sendPage, 'status');
    assert.equal(event.ok, true);
    assert.equal(event.result.signedIn, false);

    event = await call(sendPage, 'send_link', { email });
    assert.equal(event.ok, true, JSON.stringify(event));
    const oob = await waitOob(email);
    assert.ok(oob.oobCode);
    const link = `${ORIGIN}/play/callback.html?mode=signIn&oobCode=${encodeURIComponent(oob.oobCode)}&apiKey=demo-api-key&lang=en`;

    // The confirmation is in a new context with empty cookies/local storage.
    const freshCtx = await browser.newContext({ viewport: { width: 1024, height: 768 } });
    const page = await freshCtx.newPage();
    const freshLogs = [];
    page.on('console', (m) => freshLogs.push(m.text()));
    await page.goto(link);
    await page.waitForSelector('#email');
    assert.doesNotMatch(page.url(), /oobCode/);
    await page.fill('#email', 'wrong@example.test');
    await page.click('#submit');
    await page.waitForFunction(() => document.getElementById('message').textContent.includes('Check that this is the email'));
    await page.fill('#email', email);
    await page.click('#submit');
    await page.waitForURL(`${ORIGIN}/play/`, { timeout: 20000 });
    await page.waitForFunction(() => window.HHCloud);

    event = await call(page, 'status');
    assert.equal(event.ok, true);
    assert.equal(event.result.signedIn, true);
    assert.equal(event.result.verified, true);
    assert.equal(event.result.uid, user.uid);

    event = await call(page, 'read_slot', { uid: user.uid });
    assert.equal(event.ok, true, JSON.stringify(event));
    assert.equal(event.result.slot.exists, false);
    const writeId = '11111111-1111-4111-8111-111111111111';
    event = await call(page, 'write_slot', {
      uid: user.uid, baseRevision: 0, writeId, payload: JSON.stringify({ version: 6, day: 2 }),
    });
    assert.equal(event.ok, true, JSON.stringify(event));
    assert.equal(event.result.revision, 1);
    const second = await freshCtx.newPage();
    await second.goto(`${ORIGIN}/play/`);
    await second.waitForFunction(() => window.HHCloud);
    const ownerA = { uid: user.uid, owner: 'first-tab' };
    const ownerB = { uid: user.uid, owner: 'second-tab' };
    assert.equal((await call(page, 'lock_acquire', ownerA)).result.acquired, true);
    assert.equal((await call(second, 'lock_acquire', ownerB)).result.acquired, false);
    const record = { pending_payload: '{"day":2}' };
    assert.equal((await call(second, 'cache_put', { ...ownerB, record })).result.available, false);
    assert.equal((await call(second, 'cache_read', ownerB)).result.available, false);
    assert.equal((await call(page, 'cache_put', { ...ownerA, record })).result.available, true);
    await call(page, 'lock_release', ownerA);
    assert.equal((await call(second, 'lock_acquire', ownerB)).result.acquired, true);
    assert.equal((await call(second, 'cache_read', ownerB)).result.record.pending_payload, record.pending_payload);
    await second.close();
    // Another UID passed by a buggy caller is rejected as account-changed.
    event = await call(page, 'read_slot', { uid: 'someone-else' });
    assert.equal(event.ok, false);
    assert.equal(event.error.code, 'account-changed');
    // Revoking pilot access blocks reads even while the Firebase session remains.
    await adminDb.doc(`pilotAccess/${user.uid}`).set({ enabled: false });
    event = await call(page, 'read_slot', { uid: user.uid });
    assert.equal(event.ok, false);
    assert.equal(event.error.code, 'not-pilot');
    event = await call(page, 'write_slot', {
      uid: user.uid, baseRevision: 1, writeId: '22222222-2222-4222-8222-222222222222',
      payload: JSON.stringify({ version: 6, day: 3 }),
    });
    assert.equal(event.ok, false);
    assert.equal(event.error.code, 'not-pilot');
    event = await call(page, 'sign_out');
    assert.equal(event.result.signedIn, false);
    event = await call(page, 'read_slot', { uid: user.uid });
    assert.equal(event.error.code, 'not-signed-in');

    for (const text of [...logs, ...freshLogs]) {
      assert.ok(!text.includes(oob.oobCode), 'one-time code must not be logged');
      assert.ok(!text.includes(email), 'email address must not be logged');
    }
    await sendCtx.close();
    await freshCtx.close();
  } finally {
    await adminAuth.deleteUser(user.uid).catch(() => {});
    await adminDb.doc(`pilotAccess/${user.uid}`).delete().catch(() => {});
  }
});

test('invalid callback display does not leak action parameters and allows returning to the game', async () => {
  const ctx = await browser.newContext();
  const page = await ctx.newPage();
  await page.goto(`${ORIGIN}/play/callback.html?mode=signIn&oobCode=bogus&apiKey=demo-api-key`);
  assert.doesNotMatch(page.url(), /oobCode/);
  await page.fill('#email', 'synthetic@example.test');
  await page.click('#submit');
  await page.waitForFunction(() => document.getElementById('message').textContent.includes('invalid or has expired'));
  await page.click('a');
  await page.waitForURL(`${ORIGIN}/play/`);
  await ctx.close();
});
