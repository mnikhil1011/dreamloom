import type { Doc, Store } from './store';
import { Kindness } from './kindness';
import { Social } from './social';

/**
 * Every social action by name. One callable function serves them all: it
 * stays warm, and there is one door to guard.
 */
export type Action = (uid: string, data: Doc, now: number) => Promise<unknown>;

export function socialActions(store: Store): Record<string, Action> {
  const s = new Social(store);
  const k = new Kindness(store);
  return {
    hello: (u, d, now) => s.hello(u, d, now),
    setName: (u, d, now) => s.setName(u, d.name, now),
    friends: (u, _, now) => s.list(u, now),
    addByCode: (u, d, now) => s.addByCode(u, d.code, now),
    addPlayer: (u, d, now) => s.addByUid(u, d.uid, now),
    answer: (u, d, now) => s.answer(u, d.uid, d.yes, now),
    removeFriend: (u, d, now) => s.remove(u, d.uid, now),
    block: (u, d, now) => s.block(u, d.uid, now),
    unblock: (u, d, now) => s.unblock(u, d.uid, now),
    applyInvite: (u, d, now) => s.applyInvite(u, d.code, now),
    ping: (u, d, now) => s.ping(u, d, now),
    invited: (u, _, now) => s.invited(u, now),
    inbox: (u) => s.inbox(u),
    taken: (u, d) => s.taken(u, d.ids),
    sendGift: (u, d, now) => k.sendGift(u, d.uid, d.sticker, now),
    buyKind: (u, d, now) => k.buy(u, d.item, now),
    putTown: (u, d, now) => k.putTown(u, d.town, now),
    visit: (u, d, now) => k.visit(u, d.uid, now),
    sparkle: (u, d, now) => k.sparkle(u, d.uid, now),
    water: (u, d, now) => k.water(u, d.uid, now),
    visitors: (u, _, now) => k.visitors(u, now),
  };
}

/** Finds the action, or null for a name that isn't one. */
export function actionOf(actions: Record<string, Action>, name: unknown): Action | null {
  return typeof name === 'string' && Object.prototype.hasOwnProperty.call(actions, name) ? actions[name] : null;
}
