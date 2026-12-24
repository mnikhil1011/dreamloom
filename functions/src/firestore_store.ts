import type { Firestore, Transaction } from 'firebase-admin/firestore';
import type { Doc, Store, Tx } from './store';

/** The real store: Firestore transactions through the Admin SDK. */
export class FirestoreStore implements Store {
  constructor(private readonly db: Firestore) {}

  run<T>(fn: (tx: Tx) => Promise<T>): Promise<T> {
    return this.db.runTransaction(async (t: Transaction) => {
      const tx: Tx = {
        get: async (c, id) => {
          const snap = await t.get(this.db.collection(c).doc(id));
          return snap.exists ? (snap.data() as Doc) : null;
        },
        where: async (c, field, value) => {
          const q = await t.get(this.db.collection(c).where(field, '==', value));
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
