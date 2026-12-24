import { getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { FirestoreStore } from '../src/firestore_store';
import { MemoryStore, type Store } from '../src/store';

/** The same tests run in memory and, in CI, on the Firestore emulator. */
export const backends: Array<{ name: string; make: () => Promise<Store> }> = [
  { name: 'memory', make: async () => new MemoryStore() },
];

const emulator = process.env.FIRESTORE_EMULATOR_HOST;
if (emulator) {
  // Node runs each test file in its own process at the same time: a
  // project of its own keeps one file from wiping another's data.
  const project = `demo-${process.pid}`;
  const app = getApps()[0] ?? initializeApp({ projectId: project });
  const db = getFirestore(app);
  backends.push({
    name: 'firestore emulator',
    make: async () => {
      await fetch(`http://${emulator}/emulator/v1/projects/${project}/databases/(default)/documents`, { method: 'DELETE' });
      return new FirestoreStore(db);
    },
  });
}
