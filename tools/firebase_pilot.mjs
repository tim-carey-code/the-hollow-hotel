#!/usr/bin/env node
// Trusted-operator tool for the private pilot. Uses Application Default Credentials
// outside the emulators; never put a service-account key in the game client.
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

const [command, email, ...rest] = process.argv.slice(2);
const projectAt = rest.indexOf('--project');
const projectId = projectAt >= 0 ? rest[projectAt + 1] : process.env.FIREBASE_PROJECT_ID;
if (!['enroll', 'revoke', 'delete', 'status'].includes(command) || !email || !projectId) {
  console.error('Usage: node tools/firebase_pilot.mjs <enroll|revoke|delete|status> <email> --project <firebase-project-id>');
  process.exit(2);
}
const emulated = Boolean(process.env.FIREBASE_AUTH_EMULATOR_HOST || process.env.FIRESTORE_EMULATOR_HOST);
const app = initializeApp(emulated ? { projectId } : { projectId, credential: applicationDefault() }, 'pilot-admin');
const auth = getAuth(app);
const db = getFirestore(app);

async function findUser() {
  try {
    return await auth.getUserByEmail(email);
  } catch (error) {
    if (error.code === 'auth/user-not-found') return null;
    throw error;
  }
}

try {
  let user = await findUser();
  if (command === 'status') {
    if (!user) { console.log('not enrolled'); process.exit(0); }
    const access = await db.doc(`pilotAccess/${user.uid}`).get();
    const save = await db.doc(`cloudSaves/${user.uid}`).get();
    console.log(JSON.stringify({ uid: user.uid, emailVerified: user.emailVerified, access: access.exists ? access.data().enabled === true : false, hasSave: save.exists, revision: save.exists ? save.data().revision : 0 }));
    process.exit(0);
  }
  if (command === 'enroll') {
    if (!user) user = await auth.createUser({ email, emailVerified: false });
    await db.doc(`pilotAccess/${user.uid}`).set({ enabled: true });
    console.log(`enrolled ${user.uid}`);
    process.exit(0);
  }
  if (!user) throw new Error('No Firebase Auth user for that email.');
  if (command === 'revoke') {
    await db.doc(`pilotAccess/${user.uid}`).set({ enabled: false }, { merge: true });
    console.log(`revoked ${user.uid}`);
    process.exit(0);
  }
  if (command === 'delete') {
    await db.doc(`cloudSaves/${user.uid}`).delete();
    await db.doc(`pilotAccess/${user.uid}`).delete();
    await auth.deleteUser(user.uid);
    console.log(`deleted ${user.uid}`);
    process.exit(0);
  }
} catch (error) {
  console.error(`pilot tool failed: ${error.code || error.message}`);
  process.exit(1);
}
