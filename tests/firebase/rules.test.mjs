import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import {
  initializeTestEnvironment, assertSucceeds, assertFails,
} from '@firebase/rules-unit-testing';
import {
  doc, getDoc, getDocFromServer, setDoc, updateDoc, deleteDoc,
  getDocs, collection, serverTimestamp, writeBatch,
} from 'firebase/firestore';

const PROJECT = 'demo-hollow-hotel';
const env = await initializeTestEnvironment({
  projectId: PROJECT,
  firestore: { host: '127.0.0.1', port: 8080, rules: await readFile('firestore.rules', 'utf8') },
});

const alice = () => env.authenticatedContext('alice', { email: 'alice@example.test', email_verified: true }).firestore();
const unverified = () => env.authenticatedContext('unverified', { email: 'unverified@example.test', email_verified: false }).firestore();
const bob = () => env.authenticatedContext('bob', { email: 'bob@example.test', email_verified: true }).firestore();
const guest = () => env.unauthenticatedContext().firestore();
const writeId = (n) => `00000000-0000-4000-8000-${String(n).padStart(12, '0')}`;
const payload = (n = 1) => JSON.stringify({ version: 6, day: n, cash: 100 });
const envelope = (revision, p = payload(revision), id = writeId(revision)) => ({
  format: 1, revision, writeId: id, payload: p, updatedAt: serverTimestamp(), previous: null,
});
const saveRef = (db, uid = 'alice') => doc(db, 'cloudSaves', uid);

async function seedAccess(entries) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const batch = writeBatch(db);
    for (const [uid, enabled] of Object.entries(entries)) batch.set(doc(db, 'pilotAccess', uid), { enabled });
    await batch.commit();
  });
}

async function seedSave(db, data, uid = 'alice') {
  await setDoc(saveRef(db, uid), data);
}

test.beforeEach(async () => {
  await env.clearFirestore();
  await seedAccess({ alice: true, bob: true });
});
test.after(() => env.cleanup());

test('verified enrolled player reads an existing own slot only via get', async () => {
  await seedSave(alice(), envelope(1));
  const snap = await assertSucceeds(getDocFromServer(saveRef(alice())));
  assert.equal(snap.data().revision, 1);
  await assertFails(getDocFromServer(saveRef(bob(), 'alice')));
  const ownEmpty = await assertSucceeds(getDocFromServer(saveRef(bob(), 'bob')));
  assert.equal(ownEmpty.exists(), false);
  await assertFails(getDocs(collection(bob(), 'cloudSaves')));
});

test('guest, unverified user, and user without pilot access cannot read or write', async () => {
  await seedSave(alice(), envelope(1));
  for (const db of [guest(), unverified(), env.authenticatedContext('stranger', { email_verified: true }).firestore()]) {
    await assertFails(getDocFromServer(saveRef(db, 'alice')));
    await assertFails(setDoc(saveRef(db, 'alice'), envelope(2)));
  }
});

test('disabling pilot access or deleting the pilot row revokes access', async () => {
  await seedSave(alice(), envelope(1));
  await seedAccess({ alice: false });
  await assertFails(getDocFromServer(saveRef(alice())));
  await env.withSecurityRulesDisabled(async (ctx) => {
    await deleteDoc(doc(ctx.firestore(), 'pilotAccess', 'alice'));
  });
  await assertFails(getDocFromServer(saveRef(alice())));
  await assertFails(setDoc(saveRef(alice()), envelope(2)));
});

test('create requires revision one, server timestamp, exact schema and valid payload size', async () => {
  await assertSucceeds(setDoc(saveRef(alice()), envelope(1)));
  await env.clearFirestore(); await seedAccess({ alice: true });
  const bad = [
    { ...envelope(2) },
    { ...envelope(1), writeId: 'not-a-uuid' },
    { ...envelope(1), updatedAt: new Date(1) },
    { ...envelope(1), extra: true },
    { ...envelope(1), payload: 'x'.repeat(384 * 1024 + 1) },
    { ...envelope(1), payload: 3 },
    { ...envelope(1), previous: { revision: 0, payload: '{}', updatedAt: new Date(1) } },
  ];
  for (const candidate of bad) await assertFails(setDoc(saveRef(alice()), candidate));
});

test('update preserves exact prior copy, increments revision and replaces atomically', async () => {
  await seedSave(alice(), envelope(1, payload(1)));
  const first = (await getDocFromServer(saveRef(alice()))).data();
  const second = {
    ...envelope(2, payload(2)),
    previous: { revision: first.revision, payload: first.payload, updatedAt: first.updatedAt },
  };
  await assertSucceeds(setDoc(saveRef(alice()), second));
  const saved = (await getDocFromServer(saveRef(alice()))).data();
  assert.equal(saved.previous.payload, payload(1));
  assert.equal(saved.previous.revision, 1);

  // A skipped revision or substituted previous snapshot is rejected.
  await assertFails(setDoc(saveRef(alice()), {
    ...envelope(4, payload(4)),
    previous: { revision: 3, payload: payload(2), updatedAt: saved.updatedAt },
  }));
  await assertFails(setDoc(saveRef(alice()), {
    ...envelope(3, payload(3)),
    previous: { revision: 2, payload: payload(9), updatedAt: saved.updatedAt },
  }));
  // Client lists/delete and client modification of pilot enrollment are denied.
  await assertFails(deleteDoc(saveRef(alice())));
  await assertFails(setDoc(doc(alice(), 'pilotAccess', 'alice'), { enabled: true }));
});

test('two simultaneous initial writers leave one revision and reject stale replacement', async () => {
  // Rules do not themselves supply compare-and-swap; these transactions do.
  const db = alice();
  const ref = saveRef(db);
  const { runTransaction } = await import('firebase/firestore');
  const attempt = (n) => runTransaction(db, async (tx) => {
    const current = await tx.get(ref);
    if (current.exists() && current.data().revision !== 0) throw new Error('conflict');
    tx.set(ref, envelope(1, payload(n), writeId(n)));
    return n;
  });
  const settled = await Promise.allSettled([attempt(1), attempt(2)]);
  assert.equal(settled.filter((x) => x.status === 'fulfilled').length, 1);
  const after = (await getDocFromServer(ref)).data();
  await assert.rejects(runTransaction(db, async (tx) => {
    const current = await tx.get(ref);
    if (current.data().revision !== 0) throw new Error('conflict');
    tx.set(ref, envelope(1, payload(9)));
  }), /conflict/);
  assert.equal((await getDocFromServer(ref)).data().revision, after.revision);
});
