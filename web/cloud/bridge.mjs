import { initializeApp } from 'firebase/app';
import {
  getAuth, onAuthStateChanged, sendSignInLinkToEmail, signOut as firebaseSignOut,
  connectAuthEmulator,
} from 'firebase/auth';
import {
  initializeFirestore, memoryLocalCache, connectFirestoreEmulator,
} from 'firebase/firestore';
import { readSlot, writeSlot, CloudError } from './firestore.mjs';

const config = window.HH_FIREBASE_CONFIG;
if (config && window.top === window) {
  const app = initializeApp(config);
  const auth = getAuth(app);
  const db = initializeFirestore(app, { localCache: memoryLocalCache() });
  if (config.emulator) {
    connectAuthEmulator(auth, config.emulator.authUrl, { disableWarnings: true });
    connectFirestoreEmulator(db, config.emulator.firestoreHost, config.emulator.firestorePort);
  }

  const events = [];
  const locks = new Map();
  let cacheQueue = Promise.resolve();
  function queueCache(task) {
    const next = cacheQueue.then(task, task);
    cacheQueue = next.then(() => {}, () => {});
    return next;
  }
  const MAX_CACHE_BYTES = 384 * 1024;

  function authState() {
    const user = auth.currentUser;
    if (!user) return { signedIn: false };
    return {
      signedIn: true,
      verified: user.emailVerified === true,
      uid: user.uid,
      email: user.email || '',
    };
  }

  async function requireVerified() {
    await auth.authStateReady();
    const state = authState();
    if (!state.signedIn) throw new CloudError('not-signed-in', 'Sign in to use cloud saves.');
    if (!state.verified) throw new CloudError('email-not-verified', 'Finish signing in with your email link.');
    return state;
  }

  function requireUid(uid) {
    const user = auth.currentUser;
    if (!user || user.uid !== uid) throw new CloudError('account-changed', 'The signed-in account changed.');
    return user;
  }

  async function sendLink(email) {
    const clean = String(email || '').trim();
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(clean) || clean.length > 254) {
      throw new CloudError('invalid-email', 'Enter a valid email address.');
    }
    await sendSignInLinkToEmail(auth, clean, {
      url: `${window.location.origin}/play/callback.html`,
      handleCodeInApp: true,
    });
    return { sent: true };
  }

  function errorView(error) {
    if (error instanceof CloudError) {
      return { code: error.code, message: error.message, current: error.current || null };
    }
    const raw = String((error && error.code) || '');
    if (raw === 'auth/quota-exceeded') {
      return { code: 'quota', message: 'Daily sign-in email limit reached. Try again tomorrow.' };
    }
    if (raw === 'auth/invalid-email') return { code: 'invalid-email', message: 'Enter a valid email address.' };
    if (raw === 'auth/too-many-requests') {
      return { code: 'rate-limited', message: 'Too many attempts. Wait a little before trying again.' };
    }
    if (raw.includes('permission-denied')) {
      return { code: 'not-pilot', message: 'This account is not enrolled for cloud saves.' };
    }
    return { code: 'unavailable', message: 'Cloud saves are unavailable. Check your connection and try again.' };
  }

  // Small account-scoped cache. It is only consulted after a verified session has
  // been resolved; clearing it never discards server-confirmed progress.
  function openCache() {
    return new Promise((resolve, reject) => {
      if (typeof indexedDB === 'undefined') { reject(new Error('no-indexeddb')); return; }
      const request = indexedDB.open('hh-cloud-v1', 1);
      request.onupgradeneeded = () => {
        if (!request.result.objectStoreNames.contains('accounts')) {
          request.result.createObjectStore('accounts', { keyPath: 'uid' });
        }
      };
      request.onerror = () => reject(request.error || new Error('cache-open-failed'));
      request.onsuccess = () => resolve(request.result);
    });
  }

  async function cacheRead(uid) {
    if (!uid) return { available: false, record: null };
    try {
      const dbh = await openCache();
      const record = await new Promise((resolve, reject) => {
        const tx = dbh.transaction('accounts', 'readonly');
        const req = tx.objectStore('accounts').get(uid);
        req.onerror = () => reject(req.error);
        req.onsuccess = () => resolve(req.result || null);
      });
      dbh.close();
      return { available: true, record };
    } catch (_) {
      return { available: false, record: null };
    }
  }

  async function cachePut(uid, record) {
    if (!uid || !record) return { available: false };
    const pending = record.pending_payload;
    if (typeof pending === 'string' && new TextEncoder().encode(pending).length > MAX_CACHE_BYTES) {
      return { available: false };
    }
    try {
      const dbh = await openCache();
      await new Promise((resolve, reject) => {
        const tx = dbh.transaction('accounts', 'readwrite');
        tx.oncomplete = resolve;
        tx.onerror = () => reject(tx.error);
        tx.onabort = () => reject(tx.error);
        tx.objectStore('accounts').put({ ...record, uid });
      });
      dbh.close();
      return { available: true };
    } catch (_) {
      return { available: false };
    }
  }

  function lockKey(uid, owner) { return `${uid}:${owner}`; }

  async function acquireLock(uid, owner) {
    if (!navigator.locks || typeof navigator.locks.request !== 'function') {
      // Locks unavailable: the process can still use a memory-only queue, but
      // two tabs cannot be safely distinguished.
      return { acquired: true, persistent: false, lockApi: false };
    }
    return new Promise((resolve) => {
      navigator.locks.request(`hh-cloud-${uid}`, { ifAvailable: true }, async (lock) => {
        if (!lock) { resolve({ acquired: false, persistent: true, lockApi: true }); return; }
        let release;
        const held = new Promise((done) => { release = done; });
        locks.set(lockKey(uid, owner), release);
        resolve({ acquired: true, persistent: true, lockApi: true });
        await held;
      }).catch(() => resolve({ acquired: false, persistent: false, lockApi: true }));
    });
  }

  function releaseLock(uid, owner) {
    const key = lockKey(uid, owner);
    const release = locks.get(key);
    if (release) { locks.delete(key); release(); }
    return { released: Boolean(release) };
  }

  async function handle(action, args) {
    switch (action) {
      case 'status': {
        await auth.authStateReady();
        return authState();
      }
      case 'send_link':
        return sendLink(args.email);
      case 'sign_out':
        await firebaseSignOut(auth);
        return authState();
      case 'read_slot': {
        const state = await requireVerified();
        requireUid(args.uid);
        if (args.uid !== state.uid) throw new CloudError('account-changed', 'The signed-in account changed.');
        try {
          return { slot: await readSlot(db, args.uid) };
        } catch (error) {
          if (error instanceof CloudError && error.code === 'permission-denied') {
            throw new CloudError('not-pilot', 'This account is not enrolled for cloud saves.');
          }
          throw error;
        }
      }
      case 'write_slot': {
        await requireVerified();
        requireUid(args.uid);
        try {
          return await writeSlot(db, args.uid, args.baseRevision, args.writeId, args.payload);
        } catch (error) {
          if (error instanceof CloudError && error.code === 'permission-denied') {
            throw new CloudError('not-pilot', 'This account is not enrolled for cloud saves.');
          }
          throw error;
        }
      }
      case 'cache_read':
        await requireVerified();
        requireUid(args.uid);
        return locks.has(lockKey(args.uid, args.owner))
          ? queueCache(() => cacheRead(args.uid)) : { available: false };
      case 'cache_put':
        return locks.has(lockKey(args.uid, args.owner))
          ? queueCache(() => cachePut(args.uid, args.record)) : { available: false };
      case 'lock_acquire':
        return acquireLock(args.uid, args.owner);
      case 'lock_release':
        return queueCache(() => releaseLock(args.uid, args.owner));
      default:
        throw new CloudError('unknown-action', 'Unknown cloud save action.');
    }
  }

  onAuthStateChanged(auth, () => {
    events.push({ event: 'auth_changed' });
  });

  window.HHCloud = {
    dispatchPayload(raw) {
      let envelope;
      try { envelope = JSON.parse(raw); } catch (_) { return false; }
      const { id, action, args } = envelope;
      if (typeof id !== 'number' || typeof action !== 'string') return false;
      Promise.resolve()
        .then(() => handle(action, args || {}))
        .then((result) => { events.push({ id, ok: true, result }); })
        .catch((error) => { events.push({ id, ok: false, error: errorView(error) }); });
      return true;
    },
    poll() {
      if (!events.length) return '[]';
      return JSON.stringify(events.splice(0));
    },
  };
}
