import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';
import { setGlobalOptions } from 'firebase-functions/v2';
import { actionOf, socialActions } from './api';
import { FirestoreStore } from './firestore_store';
import { Invites } from './invites';
import { Push } from './push';
import { Review } from './review';

initializeApp();
setGlobalOptions({ region: 'us-central1', maxInstances: 10 });

const store = new FirestoreStore(getFirestore());
const invites = new Invites(store);
const actions = socialActions(store);
const review = new Review(store);
const push = new Push(store);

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

/** Tells the other players, if they want to know. Never spoils the call. */
async function tell(uid: string, data: Record<string, unknown>, result: unknown): Promise<void> {
  try {
    const notes = await push.notes(uid, data.do, data, result, Date.now());
    await Promise.all(notes.map(async (note) => {
      try {
        await getMessaging().send({
          fid: note.fid, notification: { title: note.title, body: note.body },
          android: { ttl: 12 * 3600 * 1000, collapseKey: 'friends', notification: { channelId: 'nudges', tag: 'friends' } },
        });
      } catch (e) {
        const code = (e as { code?: string }).code ?? '';
        if (code.includes('not-registered')) await push.gone(note.uid, note.fid);
        else console.warn('push not sent', code);
      }
    }));
  } catch (e) {
    console.warn('push failed', e);
  }
}

/** Friends, invites and everything social in 1.7: { do: 'addByCode', ... }. */
export const social = onCall(options, async (req) => {
  const uid = uidOf(req);
  const action = actionOf(actions, field(req, 'do'));
  if (!action) throw new HttpsError('invalid-argument', 'Unknown action.');
  const data = req.data as Record<string, unknown>;
  const result = await action(uid, data, Date.now());
  await tell(uid, data, result);
  // The anonymous sign-in goes with everything else.
  if (field(req, 'do') === 'deleteMe') await getAuth().deleteUser(uid);
  return { result };
});

/**
 * The owner's review page. It is a web page, so App Check with Play
 * Integrity can't vouch for it; a Google sign-in with an address listed in
 * config/admins does. Everybody else gets the same plain "no".
 */
export const moderate = onCall({ cors: true }, async (req) => {
  const t = req.auth?.token;
  if (!t?.email_verified || !(await review.isAdmin(t.email))) throw new HttpsError('permission-denied', 'Not allowed.');
  return { result: field(req, 'do') === 'act'
    ? await review.act(field(req, 'id'), field(req, 'what'), Date.now())
    : await review.queue(Date.now()) };
});
