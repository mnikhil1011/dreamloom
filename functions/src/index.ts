import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';
import { setGlobalOptions } from 'firebase-functions/v2';
import { actionOf, socialActions } from './api';
import { FirestoreStore } from './firestore_store';
import { Invites } from './invites';

initializeApp();
setGlobalOptions({ region: 'us-central1', maxInstances: 10 });

const store = new FirestoreStore(getFirestore());
const invites = new Invites(store);
const actions = socialActions(store);

// Only the real app on a real phone may call: App Check with Play
// Integrity (enforced), plus an anonymous Firebase sign-in.
const options = { enforceAppCheck: true, cors: false } as const;

function uidOf(req: CallableRequest<unknown>): string {
  const uid = req.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Sign in first.');
  return uid;
}

function field(req: CallableRequest<unknown>, name: string): unknown {
  const d = req.data;
  return d && typeof d === 'object' ? (d as Record<string, unknown>)[name] : undefined;
}

export const createCode = onCall(options, async (req) => ({
  code: await invites.createCode(uidOf(req), Date.now()),
}));

export const applyCode = onCall(options, async (req) =>
  invites.applyCode(uidOf(req), field(req, 'code'), Date.now()),
);

export const reportFirstDawn = onCall(options, async (req) =>
  invites.reportFirstDawn(uidOf(req), Date.now()),
);

export const listRewards = onCall(options, async (req) =>
  invites.listRewards(uidOf(req), Date.now()),
);

export const claimReward = onCall(options, async (req) =>
  invites.claimReward(uidOf(req), field(req, 'upTo')),
);

/** Friends, invites and everything social in 1.7: { do: 'addByCode', ... }. */
export const social = onCall(options, async (req) => {
  const uid = uidOf(req);
  const action = actionOf(actions, field(req, 'do'));
  if (!action) throw new HttpsError('invalid-argument', 'Unknown action.');
  return { result: await action(uid, req.data as Record<string, unknown>, Date.now()) };
});
