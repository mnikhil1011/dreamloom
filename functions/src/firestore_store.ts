import type { Firestore, Transaction } from 'firebase-admin/firestore';
import type { Doc, Store, Tx } from './store';

/** The real store: Firestore transactions through the Admin SDK. */
export class FirestoreStore implements Store {
  constructor(private readonly db: Firestore) {}

  /**
   * Two at once: one transaction is closed, and a read in it then fails for
   * good instead of being tried again. Nothing was written by then, so it
   * starts over.
   */
  async run<T>(fn: (tx: Tx) => Promise<T>): Promise<T> {
    for (let left = 2; ; left--) {
      let closed = false;
      try {
        return await this.once(fn, () => (closed = true));
      } catch (e) {
        if (!closed || left <= 0) throw e;
      }
    }
  }

  private once<T>(fn: (tx: Tx) => Promise<T>, onClosed: () => void): Promise<T> {
    const read = async <R>(r: Promise<R>): Promise<R> => {
      try {
        return await r;
      } catch (e) {
        if (isClosed(e)) onClosed();
        throw e;
      }
    };
    return this.db.runTransaction(async (t: Transaction) => {
      const tx: Tx = {
        get: async (c, id) => {
          const snap = await read(t.get(this.db.collection(c).doc(id)));
          return snap.exists ? (snap.data() as Doc) : null;
        },
        where: async (c, field, value) => {
          const q = await read(t.get(this.db.collection(c).where(field, '==', value)));
          return q.docs.map((d) => ({ id: d.id, data: d.data() as Doc }));
        },
        set: (c, id, d) => {
          t.set(this.db.collection(c).doc(id), d);
        },
        update: (c, id, d) => {
          t.set(this.db.collection(c).doc(id), d, { merge: true });
        },
        delete: (c, id) => {
          t.delete(this.db.collection(c).doc(id));
        },
      };
      return fn(tx);
    });
  }
}

/** INVALID_ARGUMENT: "Transaction is invalid or closed." */
export function isClosed(e: unknown): boolean {
  const x = e as { code?: unknown; message?: unknown } | null;
  return x?.code === 3 && /transaction is invalid or closed/i.test(String(x.message));
}
