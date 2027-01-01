import {
  doc, getDocFromServer, runTransaction, serverTimestamp,
} from 'firebase/firestore';

export const ENVELOPE_FORMAT = 1;
export const MAX_PAYLOAD_BYTES = 384 * 1024;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export class CloudError extends Error {
  constructor(code, message, details = null) {
    super(message);
    this.name = 'CloudError';
    this.code = code;
    this.details = details;
    this.current = details && details.current ? details.current : null;
  }
}

function byteLength(value) {
  return new TextEncoder().encode(value).length;
}

function validatePayload(payload) {
  if (typeof payload !== 'string' || payload.length === 0 || byteLength(payload) > MAX_PAYLOAD_BYTES) {
    throw new CloudError('invalid-payload', 'Save is too large or empty.');
  }
}

function stampNumber(value) {
  return value && typeof value.toMillis === 'function' ? value.toMillis() : null;
}

function envelopeView(data) {
  if (!data) return null;
  const previous = data.previous
    ? {
      revision: data.previous.revision,
      payload: data.previous.payload,
      updatedAt: stampNumber(data.previous.updatedAt),
    }
    : null;
  return {
    revision: data.revision,
    payload: data.payload,
    updatedAt: stampNumber(data.updatedAt),
    previous,
  };
}

function isMissingDoc(error) {
  return error && (error.code === 'not-found' || error.code === 'not_found');
}

export async function readSlot(db, userId) {
  let snap;
  try {
    snap = await getDocFromServer(doc(db, 'cloudSaves', userId));
  } catch (error) {
    if (isMissingDoc(error)) return { exists: false, revision: 0 };
    if (error && String(error.code || '').includes('permission')) {
      throw new CloudError('permission-denied', 'This account cannot access cloud saves.');
    }
    throw new CloudError('unavailable', 'Cloud saves are unavailable.', { cause: error && error.code });
  }
  if (!snap.exists()) return { exists: false, revision: 0 };
  return { exists: true, ...envelopeView(snap.data()) };
}

export async function writeSlot(db, userId, baseRevision, writeId, payload) {
  validatePayload(payload);
  if (!UUID.test(writeId)) throw new CloudError('invalid-write-id', 'Write ID must be a UUID.');
  if (!Number.isSafeInteger(baseRevision) || baseRevision < 0) {
    throw new CloudError('invalid-revision', 'Base revision must be a non-negative whole number.');
  }
  const ref = doc(db, 'cloudSaves', userId);
  try {
    return await runTransaction(db, async (transaction) => {
      // Always read before deciding: Firestore retries the entire callback if another
      // writer changes the document. This callback has no external side effects.
      const snap = await transaction.get(ref);
      const existing = snap.exists() ? snap.data() : null;
      if (existing && existing.writeId === writeId) {
        if (existing.payload === payload) {
          return { revision: existing.revision, idempotent: true };
        }
        throw new CloudError('write-id-reused', 'Write ID was already used for different progress.');
      }
      const currentRevision = existing ? existing.revision : 0;
      if (currentRevision !== baseRevision) {
        throw new CloudError('revision-conflict', 'Cloud save changed on another device.', {
          current: envelopeView(existing) || { revision: 0, payload: null, updatedAt: null, previous: null },
        });
      }
      const revision = currentRevision + 1;
      transaction.set(ref, {
        format: ENVELOPE_FORMAT,
        revision,
        writeId,
        payload,
        updatedAt: serverTimestamp(),
        previous: existing
          ? { revision: existing.revision, payload: existing.payload, updatedAt: existing.updatedAt }
          : null,
      });
      return { revision, idempotent: false };
    });
  } catch (error) {
    if (error instanceof CloudError) throw error;
    if (error && String(error.code || '').includes('permission')) {
      throw new CloudError('permission-denied', 'This account cannot write cloud saves.');
    }
    throw new CloudError('unavailable', 'Cloud save could not be confirmed. Retry safely.', {
      cause: error && error.code,
    });
  }
}
