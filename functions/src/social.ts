import { checkName, dreamName, type NameProblem } from './filter';
import { Invites, normaliseCode, type Random } from './invites';
import { giftsFor } from './kindness';
import type { Doc, Store, Tx } from './store';

/**
 * Profiles, friends and staged invites (1.7 plan, S1 to S3).
 *
 * The phone never reads or writes the database: every call lands here, is
 * checked, and answers with exactly what that player may see.
 *
 * Data:
 *   players/{uid}    private: code, installTime, names (changes so far),
 *                    nameAt, firstDawn, islands
 *   profiles/{uid}   the public card: name, avatar, town, dawns, islands,
 *                    showcase, badge, seen
 *   social/{uid}     friends, requests in and out, blocked (one document,
 *                    always written whole)
 *   activity/{uid}   offset, day, minutes, last, played (day numbers)
 *   referrals/{uid}  staged: true, inviter, time, start (day number),
 *                    steps (reached), due (waiting for the daily limit),
 *                    paid ({step: UTC day the inviter was paid})
 *   inbox/{uid}      items waiting for the phone (rewards, gifts)
 */
export const DAY_MS = 24 * 3600 * 1000;
/** The Town Level a player has settled in at (Balance.inviteTownLevel):
 * the open rooms, clans and the friend's gift start there. The game sends it
 * as 'dawns', the name from before 1.9. */
export const SETTLED_LEVEL = 8;
export const MAX_FRIENDS = 100;
export const MAX_REQUESTS = 50;
export const REQUEST_DAYS = 14;
export const PLAYED_MINUTES = 10;
/** The game reports every 5 minutes; a longer gap is a new session. */
export const PING_GAP_MS = 7 * 60 * 1000;
export const INVITE_WINDOW_DAYS = 7;
export const STEP_DAY_CAP = 10;
export const MAX_INVITED = 50;
export const LADDER = [1, 3, 5, 10, 25];

export type Refused<R extends string> = { ok: false; reason: R };

export interface Card {
  uid: string;
  name: string;
  avatar: string;
  town: number;
  dawns: number;
  islands: number;
  showcase: string[];
  badge: number;
  /** Days since they last played, 0 = today; capped at 30. */
  away: number;
  code?: string;
  /** Last week's place in the league, 1 to 3, shown for a week. */
  frame: number;
  clan?: string;
}

/** One friendship as one side keeps it (see kindness.ts). */
export interface Friend {
  since: number;
  points?: number;
  sentDay?: number;
  sent?: number;
  waterDay?: number;
}

export interface SocialDoc {
  friends: Record<string, Friend>;
  in: Record<string, number>;
  out: Record<string, number>;
  blocked: Record<string, number>;
  /** Players who blocked this one; never shown to anybody. */
  shut?: Record<string, number>;
  kindness?: number;
  owned?: string[];
}

/** What an inbox item gives. The phone turns it into game rewards. */
export interface InboxItem {
  id: string;
  kind: string;
  at: number;
  from?: string;
  stars?: number;
  boostHours?: number;
  lantern?: boolean;
  ladder?: number;
  /** Dream dust: minutes of the town's income. */
  minutes?: number;
  avatar?: string;
  sticker?: string;
  tier?: number;
  place?: number;
  zone?: string;
  /** One island material from a clanmate. */
  item?: string;
}

export type AddReason =
  | 'invalid' | 'own-code' | 'already-friends' | 'already-sent' | 'blocked' | 'full' | 'too-many';
export type InviteReason = 'invalid' | 'own-code' | 'already-applied' | 'window-closed';

/** Rewards of the four steps: the new player's and the inviter's. */
export const STEPS: Record<number, { friend: Partial<InboxItem>; inviter: Partial<InboxItem> }> = {
  1: { friend: { stars: 50 }, inviter: { stars: 50 } },
  2: { friend: { boostHours: 12 }, inviter: { stars: 50 } },
  3: { friend: { stars: 100 }, inviter: { stars: 100 } },
  4: { friend: { lantern: true }, inviter: { lantern: true } },
};

export const dayOf = (now: number, offsetMinutes = 0): number =>
  Math.floor((now + offsetMinutes * 60_000) / DAY_MS);

const num = (v: unknown, fallback = 0): number =>
  typeof v === 'number' && Number.isFinite(v) ? v : fallback;
const count = (v: unknown, max: number): number =>
  Math.max(0, Math.min(max, Math.floor(num(v))));
const own = (o: object, k: string): boolean => Object.prototype.hasOwnProperty.call(o, k);

/** Ids go into document paths: only the shapes Firebase Auth makes. */
export const isUid = (v: unknown): v is string =>
  typeof v === 'string' && /^[A-Za-z0-9_-]{1,64}$/.test(v) && !/^__/.test(v);

export async function readSocial(tx: Tx, uid: string, now: number): Promise<SocialDoc> {
  const d = (await tx.get('social', uid)) as Partial<SocialDoc> | null;
  const fresh = (m: Record<string, number> = {}): Record<string, number> =>
    Object.fromEntries(Object.entries(m).filter(([, at]) => now - at < REQUEST_DAYS * DAY_MS));
  return {
    friends: d?.friends ?? {}, in: fresh(d?.in), out: fresh(d?.out), blocked: d?.blocked ?? {}, shut: d?.shut ?? {},
    kindness: d?.kindness ?? 0, owned: d?.owned ?? [],
  };
}

export const writeSocial = (tx: Tx, uid: string, d: SocialDoc): void =>
  tx.set('social', uid, d as unknown as Doc);

export const isApart = (a: SocialDoc, aUid: string, b: SocialDoc, bUid: string): boolean =>
  own(a.blocked, bUid) || own(b.blocked, aUid);

interface Inbox {
  items: InboxItem[];
}

export async function readInbox(tx: Tx, uid: string): Promise<Inbox> {
  const d = await tx.get('inbox', uid);
  return { items: (d?.items as InboxItem[] | undefined) ?? [] };
}

/** Ids say what an item is for, so nothing can be put in twice. */
export function put(box: Inbox, item: InboxItem): void {
  if (!box.items.some((i) => i.id === item.id)) box.items.push(item);
}

export const writeInbox = (tx: Tx, uid: string, box: Inbox): void =>
  tx.set('inbox', uid, box as unknown as Doc);

export async function moreWords(tx: Tx): Promise<string[]> {
  const w = (await tx.get('config', 'filter'))?.words;
  return Array.isArray(w) ? w.filter((x): x is string => typeof x === 'string') : [];
}

export class Social {
  private readonly codes: Invites;

  constructor(
    private readonly store: Store,
    private readonly random: Random = Math.random,
  ) {
    this.codes = new Invites(store, random);
  }

  // ----------------------------------------------------------- profile

  /**
   * Called when the game opens and now and then: makes the account the
   * first time and keeps the public card fresh.
   */
  async hello(uid: string, data: Doc, now: number): Promise<{ me: Card; nameIsFree: boolean }> {
    const code = await this.codes.createCode(uid, now);
    return this.store.run(async (tx) => {
      const player = (await tx.get('players', uid)) ?? {};
      const before = await tx.get('profiles', uid);
      const owned = data.avatar && String(data.avatar).startsWith('cap_kind_')
        ? (await readSocial(tx, uid, now)).owned ?? [] : null;
      const avatar = typeof data.avatar === 'string' && /^[a-z0-9_]{1,32}$/.test(data.avatar)
        && (owned === null || owned.includes(data.avatar))
        ? data.avatar : ((before?.avatar as string | undefined) ?? 'luma');
      const showcase = Array.isArray(data.showcase)
        ? data.showcase.filter((x): x is string => typeof x === 'string' && /^[a-z0-9_]{1,40}$/.test(x)).slice(0, 3)
        : ((before?.showcase as string[] | undefined) ?? []);
      const profile: Doc = {
        name: before?.name ?? dreamName(this.random),
        avatar,
        showcase,
        town: count(data.town ?? before?.town, 1_000_000),
        dawns: count(data.dawns ?? before?.dawns, 100_000),
        islands: count(data.islands ?? before?.islands, 3),
        badge: num(before?.badge),
        seen: now,
      };
      tx.update('profiles', uid, profile);
      return { me: { ...toCard(uid, { ...(before ?? {}), ...profile }, now), code }, nameIsFree: num(player.names) === 0 };
    });
  }

  setName(uid: string, raw: unknown, now: number):
    Promise<{ ok: true; name: string; wasFree: boolean } | Refused<NameProblem | 'too-soon'>> {
    return this.store.run(async (tx) => {
      const checked = checkName(raw, await moreWords(tx));
      if (!checked.ok) return checked;
      const player = await tx.get('players', uid);
      const profile = await tx.get('profiles', uid);
      const names = num(player?.names);
      // The same name again is a retry whose answer was lost.
      if (profile?.name === checked.name) return { ok: true, name: checked.name, wasFree: true };
      if (names > 0 && now - num(player?.nameAt) < DAY_MS) return { ok: false, reason: 'too-soon' };
      tx.update('players', uid, { names: names + 1, nameAt: now });
      tx.update('profiles', uid, { name: checked.name });
      return { ok: true, name: checked.name, wasFree: names === 0 };
    });
  }

  // ----------------------------------------------------------- friends

  /** Your friends, requests both ways, and who you blocked. */
  list(uid: string, now: number): Promise<{
    friends: Array<Card & { since: number; points: number; gift: boolean; water: boolean }>;
    asking: Card[]; asked: Card[]; blocked: Card[]; kindness: number; owned: string[];
  }> {
    return this.store.run(async (tx) => {
      const s = await readSocial(tx, uid, now);
      const cards = async (ids: string[]): Promise<Card[]> => {
        const got = await Promise.all(ids.map(async (id) => ({ id, d: await tx.get('profiles', id) })));
        return got.flatMap(({ id, d }) => (d ? [toCard(id, d, now)] : []));
      };
      const friends = await cards(Object.keys(s.friends));
      return {
        // gift and water: whether they can be given today.
        friends: friends.map((c) => {
          const f = s.friends[c.uid];
          const today = dayOf(now);
          return {
            ...c,
            since: f.since,
            points: f.points ?? 0,
            gift: f.sentDay !== today || (f.sent ?? 0) < giftsFor(f.points ?? 0),
            water: f.waterDay !== today,
          };
        }),
        kindness: s.kindness ?? 0,
        owned: s.owned ?? [],
        asking: await cards(Object.keys(s.in)),
        asked: await cards(Object.keys(s.out)),
        blocked: await cards(Object.keys(s.blocked)),
      };
    });
  }

  addByCode(uid: string, rawCode: unknown, now: number):
    Promise<{ ok: true; friends: boolean } | Refused<AddReason>> {
    return this.store.run(async (tx): Promise<{ ok: true; friends: boolean } | Refused<AddReason>> => {
      const code = normaliseCode(rawCode);
      const owner = code ? (await tx.get('codes', code))?.owner : undefined;
      if (typeof owner !== 'string') return { ok: false, reason: 'invalid' };
      return this.ask(tx, uid, owner, now);
    });
  }

  /** Asks a player met in the game (a clanmate, a league rival). */
  addByUid(uid: string, other: unknown, now: number):
    Promise<{ ok: true; friends: boolean } | Refused<AddReason>> {
    return this.store.run(async (tx): Promise<{ ok: true; friends: boolean } | Refused<AddReason>> => {
      if (!isUid(other) || !(await tx.get('profiles', other))) return { ok: false, reason: 'invalid' };
      return this.ask(tx, uid, other, now);
    });
  }

  private async ask(tx: Tx, uid: string, other: string, now: number):
    Promise<{ ok: true; friends: boolean } | Refused<AddReason>> {
    if (other === uid) return { ok: false, reason: 'own-code' };
    const mine = await readSocial(tx, uid, now);
    const theirs = await readSocial(tx, other, now);
    if (own(mine.blocked, other)) return { ok: false, reason: 'blocked' };
    if (own(mine.friends, other)) return { ok: false, reason: 'already-friends' };
    if (own(mine.out, other)) return { ok: false, reason: 'already-sent' };
    if (Object.keys(mine.friends).length >= MAX_FRIENDS) return { ok: false, reason: 'full' };
    if (own(mine.in, other)) {
      // They asked first: asking back is a yes.
      if (Object.keys(theirs.friends).length >= MAX_FRIENDS) return { ok: false, reason: 'full' };
      befriend(uid, mine, other, theirs, now);
      writeSocial(tx, uid, mine);
      writeSocial(tx, other, theirs);
      return { ok: true, friends: true };
    }
    if (Object.keys(mine.out).length >= MAX_REQUESTS) return { ok: false, reason: 'too-many' };
    mine.out[other] = now;
    writeSocial(tx, uid, mine);
    // Someone who blocked you never learns of it, and neither do you.
    if (!own(theirs.blocked, uid) && Object.keys(theirs.in).length < MAX_REQUESTS) {
      theirs.in[uid] = now;
      writeSocial(tx, other, theirs);
    }
    return { ok: true, friends: false };
  }

  answer(uid: string, other: unknown, yes: unknown, now: number):
    Promise<{ ok: true; friends: boolean } | Refused<'gone' | 'full'>> {
    return this.store.run(async (tx): Promise<{ ok: true; friends: boolean } | Refused<'gone' | 'full'>> => {
      if (!isUid(other)) return { ok: false, reason: 'gone' };
      const mine = await readSocial(tx, uid, now);
      const theirs = await readSocial(tx, other, now);
      if (own(mine.friends, other)) return { ok: true, friends: true };
      if (!own(mine.in, other)) return { ok: false, reason: 'gone' };
      if (yes === true) {
        if (Object.keys(mine.friends).length >= MAX_FRIENDS || Object.keys(theirs.friends).length >= MAX_FRIENDS) {
          return { ok: false, reason: 'full' };
        }
        befriend(uid, mine, other, theirs, now);
        writeSocial(tx, other, theirs);
      } else {
        // The other side keeps "asked": a no is never announced.
        delete mine.in[other];
      }
      writeSocial(tx, uid, mine);
      return { ok: true, friends: yes === true };
    });
  }

  remove(uid: string, other: unknown, now: number): Promise<{ ok: true }> {
    return this.part(uid, other, now, false);
  }

  /** Ends everything between the two, both ways, until unblocked. */
  block(uid: string, other: unknown, now: number): Promise<{ ok: true }> {
    return this.part(uid, other, now, true);
  }

  unblock(uid: string, other: unknown, now: number): Promise<{ ok: true }> {
    return this.store.run(async (tx) => {
      const mine = await readSocial(tx, uid, now);
      if (isUid(other) && own(mine.blocked, other)) {
        const theirs = await readSocial(tx, other, now);
        delete mine.blocked[other];
        writeSocial(tx, uid, mine);
        if (theirs.shut && own(theirs.shut, uid)) {
          delete theirs.shut[uid];
          writeSocial(tx, other, theirs);
        }
      }
      return { ok: true as const };
    });
  }

  private part(uid: string, other: unknown, now: number, block: boolean): Promise<{ ok: true }> {
    return this.store.run(async (tx) => {
      if (!isUid(other) || other === uid) return { ok: true as const };
      const mine = await readSocial(tx, uid, now);
      const theirs = await readSocial(tx, other, now);
      const known = own(theirs.friends, uid) || own(theirs.in, uid) || own(theirs.out, uid);
      for (const [d, id] of [[mine, other], [theirs, uid]] as const) {
        delete d.friends[id];
        delete d.in[id];
        delete d.out[id];
      }
      const real = block && (await tx.get('profiles', other)) !== null;
      if (block) mine.blocked[other] = now;
      if (real) theirs.shut = { ...(theirs.shut ?? {}), [uid]: now };
      writeSocial(tx, uid, mine);
      if (known || real) writeSocial(tx, other, theirs);
      return { ok: true as const };
    });
  }

  // ----------------------------------------------------------- invites

  /**
   * A new player followed a friend's link (or typed the code in their
   * first week): friends at once, and the friend's steps start counting.
   */
  applyInvite(uid: string, rawCode: unknown, now: number):
    Promise<{ ok: true; inviter: Card | null } | Refused<InviteReason>> {
    return this.store.run(async (tx): Promise<{ ok: true; inviter: Card | null } | Refused<InviteReason>> => {
      const code = normaliseCode(rawCode);
      const owner = code ? (await tx.get('codes', code))?.owner : undefined;
      const player = await tx.get('players', uid);
      const referral = await tx.get('referrals', uid);
      const inviter = typeof owner === 'string' ? owner : null;
      const card = inviter ? await tx.get('profiles', inviter) : null;
      const answer = { ok: true as const, inviter: inviter && card ? toCard(inviter, card, now) : null };
      const linked = referral?.inviter ?? player?.invitedBy;
      if (linked) return inviter === linked ? answer : { ok: false, reason: 'already-applied' };
      if (now - num(player?.installTime, now) > INVITE_WINDOW_DAYS * DAY_MS) {
        return { ok: false, reason: 'window-closed' };
      }
      if (!inviter) return { ok: false, reason: 'invalid' };
      if (inviter === uid) return { ok: false, reason: 'own-code' };
      const mine = await readSocial(tx, uid, now);
      const theirs = await readSocial(tx, inviter, now);
      const activity = await tx.get('activity', uid);

      tx.update('players', uid, { invitedBy: inviter, installTime: num(player?.installTime, now) });
      tx.set('referrals', uid, {
        staged: true, inviter, time: now, start: dayOf(now, num(activity?.offset)), steps: [], due: [], paid: {},
      });
      const room = Object.keys(mine.friends).length < MAX_FRIENDS && Object.keys(theirs.friends).length < MAX_FRIENDS;
      if (room && !isApart(mine, uid, theirs, inviter)) {
        befriend(uid, mine, inviter, theirs, now);
        writeSocial(tx, uid, mine);
        writeSocial(tx, inviter, theirs);
      }
      return answer;
    });
  }

  /**
   * "Still playing", sent when a session starts and every 5 minutes. The
   * server measures the time itself: only the gap since the last call
   * counts, so calling more often gives nothing.
   */
  ping(uid: string, data: Doc, now: number): Promise<{ minutes: number; played: number; inbox: number }> {
    return this.store.run(async (tx) => {
      const a = await tx.get('activity', uid);
      const player = await tx.get('players', uid);
      // The first time zone stays: changing it can't make extra days.
      const offset = typeof a?.offset === 'number'
        ? a.offset : Math.max(-720, Math.min(840, Math.round(num(data.offset))));
      const day = dayOf(now, offset);
      const gap = now - num(a?.last);
      const same = a?.day === day;
      const minutes = (same ? num(a?.minutes) : 0) + (gap > 0 && gap <= PING_GAP_MS ? gap / 60_000 : 0);
      const played = [...((a?.played as number[] | undefined) ?? [])];
      if (minutes >= PLAYED_MINUTES && !played.includes(day)) played.push(day);
      const p: Doc = {
        installTime: num(player?.installTime, now),
        firstDawn: player?.firstDawn ?? (count(data.dawns, 1e6) >= SETTLED_LEVEL ? now : null),
        islands: Math.max(num(player?.islands), count(data.islands, 3)),
      };
      const waiting = await this.climb(tx, uid, played, p, now);
      tx.set('activity', uid, { offset, day, minutes, last: now, played: played.slice(-60) });
      if (p.firstDawn === null) delete p.firstDawn;
      tx.update('players', uid, p);
      return { minutes: Math.floor(minutes), played: played.length, inbox: waiting };
    });
  }

  /** New steps of an invited player. Reads first, then writes. */
  private async climb(tx: Tx, uid: string, played: number[], player: Doc, now: number): Promise<number> {
    const box = await readInbox(tx, uid);
    const ref = await tx.get('referrals', uid);
    if (!ref?.staged) return box.items.length;
    const start = num(ref.start);
    const within = (days: number): number => played.filter((d) => d >= start && d < start + days).length;
    const steps = ref.steps as number[];
    const reached = [
      // Three days takes three days: nothing sooner than two nights.
      within(10_000) >= 3 ? 1 : 0,
      typeof player.firstDawn === 'number' && within(10_000) >= 1 ? 2 : 0,
      within(14) >= 7 ? 3 : 0,
      num(player.islands) >= 1 && within(30) >= 14 ? 4 : 0,
    ].filter((n) => n > 0 && !steps.includes(n));
    if (reached.length === 0) return box.items.length;
    const inviter = ref.inviter as string;
    const pay = await this.inviterBooks(tx, inviter);
    const next: Doc = { ...ref, steps: [...steps, ...reached], due: [...(ref.due as number[]), ...reached] };
    for (const n of reached) put(box, { id: `friend-${n}`, kind: 'welcome', at: now, ...STEPS[n].friend });
    const mine = pay.refs.find((r) => r.id === uid);
    if (mine) mine.data = next;
    this.settle(tx, inviter, pay, now, uid);
    writeInbox(tx, uid, box);
    return box.items.length;
  }

  private async inviterBooks(tx: Tx, inviter: string): Promise<{
    refs: Array<{ id: string; data: Doc }>; box: Inbox; names: Map<string, string>; badge: number;
  }> {
    const refs = (await tx.where('referrals', 'inviter', inviter)).filter((r) => r.data.staged === true);
    const box = await readInbox(tx, inviter);
    const badge = num((await tx.get('profiles', inviter))?.badge);
    const names = new Map<string, string>();
    for (const r of refs) {
      names.set(r.id, ((await tx.get('profiles', r.id))?.name as string | undefined) ?? '');
    }
    return { refs, box, names, badge };
  }

  /** Pays the inviter what is due, as far as today's limits allow. */
  private settle(
    tx: Tx, inviter: string,
    books: { refs: Array<{ id: string; data: Doc }>; box: Inbox; names: Map<string, string>; badge: number },
    now: number, changed?: string,
  ): void {
    const today = dayOf(now);
    const paidOf = (r: { data: Doc }): Record<string, number> => (r.data.paid as Record<string, number>) ?? {};
    const { refs, box } = books;
    refs.sort((a, b) => num(a.data.time) - num(b.data.time));
    let gave = false;
    for (const r of refs) {
      const due = [...((r.data.due as number[]) ?? [])];
      const left: number[] = [];
      let touched = r.id === changed;
      for (const n of due) {
        const known = Object.keys(paidOf(r)).length > 0;
        if (!known && refs.filter((x) => Object.keys(paidOf(x)).length > 0).length >= MAX_INVITED) {
          touched = true; // past the 50 friends that count: nothing more
          continue;
        }
        if (refs.filter((x) => paidOf(x)[n] === today).length >= STEP_DAY_CAP) {
          left.push(n);
          continue;
        }
        r.data = { ...r.data, paid: { ...paidOf(r), [n]: today } };
        put(box, { id: `invite-${r.id}-${n}`, kind: 'invite', at: now, from: books.names.get(r.id) ?? '', ...STEPS[n].inviter });
        gave = touched = true;
      }
      if (touched) {
        r.data = { ...r.data, due: left };
        tx.set('referrals', r.id, r.data);
      }
    }
    const stayed = refs.filter((r) => own(paidOf(r), '3')).length;
    if (stayed > books.badge) {
      for (const rung of LADDER) {
        if (stayed >= rung && books.badge < rung) put(box, { id: `ladder-${rung}`, kind: 'ladder', at: now, ladder: rung });
      }
      tx.update('profiles', inviter, { badge: stayed });
    }
    if (gave) writeInbox(tx, inviter, box);
  }

  /** The friends who came through your link, and how far each one is. */
  invited(uid: string, now: number): Promise<Array<{ name: string; steps: number[]; played: number }>> {
    return this.store.run(async (tx) => {
      const books = await this.inviterBooks(tx, uid);
      const played = new Map<string, number>();
      for (const r of books.refs) {
        const days = ((await tx.get('activity', r.id))?.played as number[] | undefined) ?? [];
        played.set(r.id, days.filter((d) => d >= num(r.data.start)).length);
      }
      this.settle(tx, uid, books, now);
      return books.refs.map((r) => ({
        name: books.names.get(r.id) ?? '', steps: (r.data.steps as number[]) ?? [], played: played.get(r.id) ?? 0,
      }));
    });
  }

  // ------------------------------------------------------------- inbox

  inbox(uid: string): Promise<InboxItem[]> {
    return this.store.run(async (tx) => (await readInbox(tx, uid)).items);
  }

  /**
   * The phone saved these items: forget them. The phone keeps the ids
   * until this answers, so a lost answer never pays twice or not at all.
   */
  taken(uid: string, ids: unknown): Promise<{ left: number }> {
    return this.store.run(async (tx) => {
      const box = await readInbox(tx, uid);
      const gone = new Set(Array.isArray(ids) ? ids.slice(0, 200) : []);
      const items = box.items.filter((i) => !gone.has(i.id));
      if (items.length !== box.items.length) writeInbox(tx, uid, { items });
      return { left: items.length };
    });
  }
}

export function befriend(a: string, sa: SocialDoc, b: string, sb: SocialDoc, now: number): void {
  for (const [d, id] of [[sa, b], [sb, a]] as const) {
    d.friends[id] ??= { since: now };
    delete d.in[id];
    delete d.out[id];
  }
}

export function toCard(uid: string, d: Doc, now: number): Card {
  const frame = d.frame as { week: number; place: number } | undefined;
  return {
    uid,
    name: (d.name as string) ?? '',
    avatar: (d.avatar as string) ?? 'luma',
    town: num(d.town),
    dawns: num(d.dawns),
    islands: num(d.islands),
    showcase: (d.showcase as string[]) ?? [],
    badge: num(d.badge),
    away: Math.max(0, Math.min(30, dayOf(now) - dayOf(num(d.seen)))),
    frame: frame?.week === Math.floor((dayOf(now) + 3) / 7) ? num(frame.place) : 0,
    ...(typeof d.clan === 'string' ? { clan: d.clan } : {}),
  };
}
