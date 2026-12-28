import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import type { Firestore } from 'firebase-admin/firestore';
import { FirestoreStore } from '../src/firestore_store';

/** A database whose reads fail with [errors], one after the other. */
function db(errors: unknown[]) {
  const seen = { runs: 0 };
  const t = {
    get: async () => {
      const e = errors.shift();
      if (e) throw e;
      return { exists: false };
    },
  };
  const fake = {
    collection: () => ({ doc: () => ({}) }),
    runTransaction: async (fn: (x: unknown) => Promise<unknown>) => {
      seen.runs++;
      return fn(t);
    },
  };
  return { store: new FirestoreStore(fake as unknown as Firestore), seen };
}

const closed = () => Object.assign(new Error('3 INVALID_ARGUMENT: Transaction is invalid or closed.'), { code: 3 });

describe('the real store', () => {
  it('starts over when its transaction was closed', async () => {
    const { store, seen } = db([closed(), closed()]);
    assert.equal(await store.run((tx) => tx.get('a', 'b')), null);
    assert.equal(seen.runs, 3);
  });

  it('gives up after three, and at once on anything else', async () => {
    const a = db([closed(), closed(), closed()]);
    await assert.rejects(a.store.run((tx) => tx.get('a', 'b')), /closed/);
    assert.equal(a.seen.runs, 3);
    const b = db([new Error('no')]);
    await assert.rejects(b.store.run((tx) => tx.get('a', 'b')), /no/);
    assert.equal(b.seen.runs, 1);
    // Thrown by the work itself, not by a read: it may have been written.
    const c = db([]);
    await assert.rejects(c.store.run(async () => { throw closed(); }), /closed/);
    assert.equal(c.seen.runs, 1);
  });
});
