import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, getDocFromServer, setDoc, serverTimestamp, writeBatch } from 'firebase/firestore';
import {
  readSlot, writeSlot, CloudError, MAX_PAYLOAD_BYTES, ENVELOPE_FORMAT,
} from '../../web/cloud/firestore.mjs';

const env = await initializeTestEnvironment({
  projectId: 'demo-hollow-cloud',
  firestore: { host: '127.0.0.1', port: 8080, rules: await readFile('firestore.rules', 'utf8') },
});
const dbFor = (uid) => env.authenticatedContext(uid, { email: `${uid}@example.test`, email_verified: true }).firestore();
const db = dbFor('alice');
const ref = doc(db, 'cloudSaves', 'alice');
const payload = (n = 1) => JSON.stringify({ version: 6, day: n, cash: 100, notes: 'café' });
const uid = (n) => `00000000-0000-4000-8000-${String(n).padStart(12, '0')}`;

async function reset() {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const admin = ctx.firestore();
    const batch = writeBatch(admin);
    for (const name of ['alice', 'bob']) batch.set(doc(admin, 'pilotAccess', name), { enabled: true });
    await batch.commit();
  });
}
test.beforeEach(reset);
test.after(() => env.cleanup());

test('missing slot is distinguishable from a stored one and first write creates revision 1', async () => {
  assert.deepEqual(await readSlot(db, 'alice'), { exists: false, revision: 0 });
  const written = await writeSlot(db, 'alice', 0, uid(1), payload(1));
  assert.equal(written.revision, 1);
  const read = await readSlot(db, 'alice');
  assert.equal(read.exists, true);
  assert.equal(read.revision, 1);
  assert.equal(read.payload, payload(1));
  assert.equal(typeof read.updatedAt, 'number');
  assert.equal(read.previous, null);
});

test('replacement atomically retains the prior copy and recovery creates a newer revision', async () => {
  await writeSlot(db, 'alice', 0, uid(1), payload(1));
  const second = await writeSlot(db, 'alice', 1, uid(2), payload(2));
  assert.equal(second.revision, 2);
  const read = await readSlot(db, 'alice');
  assert.equal(read.revision, 2);
  assert.equal(read.previous.revision, 1);
  assert.equal(read.previous.payload, payload(1));
  const restored = await writeSlot(db, 'alice', read.revision, uid(3), read.previous.payload);
  assert.equal(restored.revision, 3);
  const after = await readSlot(db, 'alice');
  assert.equal(after.payload, payload(1));
  assert.equal(after.previous.payload, payload(2));
});

test('a repeated write ID is idempotent only for the same payload', async () => {
  await writeSlot(db, 'alice', 0, uid(1), payload(1));
  const retry = await writeSlot(db, 'alice', 0, uid(1), payload(1));
  assert.equal(retry.revision, 1);
  assert.equal(retry.idempotent, true);
  const snap = await getDocFromServer(ref);
  assert.equal(snap.data().revision, 1);
  await assert.rejects(writeSlot(db, 'alice', 0, uid(1), payload(9)), (err) => err instanceof CloudError && err.code === 'write-id-reused');
  assert.equal((await getDocFromServer(ref)).data().revision, 1);
});

test('stale writes fail without changing the stored snapshot', async () => {
  await writeSlot(db, 'alice', 0, uid(1), payload(1));
  await writeSlot(db, 'alice', 1, uid(2), payload(2));
  await assert.rejects(
    writeSlot(db, 'alice', 1, uid(3), payload(3)),
    (err) => err instanceof CloudError && err.code === 'revision-conflict' && err.current.revision === 2 && err.current.payload === payload(2),
  );
  const read = await readSlot(db, 'alice');
  assert.equal(read.revision, 2);
  assert.equal(read.payload, payload(2));
  assert.equal(read.previous.payload, payload(1));
});

test('two simultaneous first writes cannot both succeed', async () => {
  const results = await Promise.allSettled([
    writeSlot(dbFor('alice'), 'alice', 0, uid(1), payload(1)),
    writeSlot(dbFor('alice'), 'alice', 0, uid(2), payload(2)),
  ]);
  assert.equal(results.filter((r) => r.status === 'fulfilled').length, 1);
  const rejected = results.find((r) => r.status === 'rejected');
  assert.equal(rejected.reason.code, 'revision-conflict');
  const read = await readSlot(db, 'alice');
  assert.equal(read.revision, 1);
  assert.ok([payload(1), payload(2)].includes(read.payload));
});

test('invalid or oversized payloads fail before writing and another account cannot read', async () => {
  for (const bad of ['', 'x'.repeat(MAX_PAYLOAD_BYTES + 1), 'x'.repeat(MAX_PAYLOAD_BYTES + 1) + 'é']) {
    await assert.rejects(writeSlot(db, 'alice', 0, uid(1), bad), (err) => err instanceof CloudError && err.code === 'invalid-payload');
  }
  await assert.rejects(writeSlot(db, 'alice', 0, 'bad', payload(1)), (err) => err.code === 'invalid-write-id');
  await writeSlot(db, 'alice', 0, uid(1), payload(1));
  await assert.rejects(readSlot(dbFor('bob'), 'alice'), (err) => err.code === 'permission-denied' || err.code === 'permission');
});

test('envelope format stays explicit for future migrations', () => {
  assert.equal(ENVELOPE_FORMAT, 1);
});
