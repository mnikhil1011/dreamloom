import {
  dayOf, DAY_MS, isApart, isUid, put, readInbox, readSocial, toCard, writeInbox, writeSocial,
  type Card, type InboxItem, type Refused, type SocialDoc,
} from './social';
import type { Doc, Store, Tx } from './store';

/**
 * Daily gifts, friendship levels and town visits (1.7 plan, S4 and S5).
 *
 *   social/{uid}.friends[friend]  points (the same on both sides), sentDay,
 *                                 sent (gifts that day), waterDay
 *   social/{uid}.kindness, owned  tokens, and what they bought
 *   towns/{uid}                   data (a snapshot of the town as JSON text),
 *                                 at, sparkles, sparkDay ({visitor: day}),
 *                                 visitors (the last ones)
 *
 * Days here are UTC days: the same for both friends.
 */
export const GIFTS_A_DAY = 30;
export const GIFT_ROOM = 30;
export const WATER_ROOM = 3;
export const LEVELS = [0, 6, 18, 36, 60];
/** Bytes of a town snapshot. */
export const TOWN_MAX = 20_000;
export const TOWN_EVERY_MS = 5 * 60 * 1000;
const VISITORS = 20;
const VISITOR_DAYS = 14;
export const STICKERS = ['hug', 'moon', 'star', 'heart', 'sleep', 'cake'];

/** What Kindness buys: nightcaps for the profile card. Looks only. */
export const KIND_SHOP: Record<string, number> = {
  cap_kind_gold: 20, cap_kind_night: 30, cap_kind_blossom: 40, cap_kind_ember: 60, cap_kind_frost: 80,
  cap_kind_aurora: 120,
};

export const levelOf = (points: number): number => LEVELS.filter((p) => points >= p).length;

export class Kindness {
  constructor(private readonly store: Store) {}

  // ------------------------------------------------------------- gifts

  sendGift(uid: string, other: unknown, sticker: unknown, now: number):
    Promise<{ ok: true; kindness: number; level: number } | Refused<'not-friends' | 'sent' | 'enough' | 'full'>> {
    return this.store.run(async (tx): Promise<{ ok: true; kindness: number; level: number }
      | Refused<'not-friends' | 'sent' | 'enough' | 'full'>> => {
      if (!isUid(other)) return { ok: false, reason: 'not-friends' };
      const mine = await readSocial(tx, uid, now);
      const theirs = await readSocial(tx, other, now);
      const f = mine.friends[other];
      if (!f || !theirs.friends[uid]) return { ok: false, reason: 'not-friends' };
      const today = dayOf(now);
      const sent = f.sentDay === today ? f.sent ?? 0 : 0;
      // Good friends (level 3) can send two a day.
      if (sent >= giftsFor(f.points ?? 0)) return { ok: false, reason: 'sent' };
      const all = Object.values(mine.friends).reduce((n, x) => n + (x.sentDay === today ? x.sent ?? 0 : 0), 0);
      if (all >= GIFTS_A_DAY) return { ok: false, reason: 'enough' };
      const box = await readInbox(tx, other);
      if (box.items.filter((i) => i.kind === 'gift').length >= GIFT_ROOM) return { ok: false, reason: 'full' };
      const me = await tx.get('profiles', uid);
      put(box, {
        id: `gift-${uid}-${today}-${sent}`,
        kind: 'gift',
        at: now,
        from: (me?.name as string | undefined) ?? '',
        avatar: (me?.avatar as string | undefined) ?? '',
        sticker: STICKERS.includes(sticker as string) ? (sticker as string) : STICKERS[0],
        minutes: isWeekend(now) ? 4 : 2,
      });
      f.sentDay = today;
      f.sent = sent + 1;
      closer(uid, mine, other, theirs);
      mine.kindness = (mine.kindness ?? 0) + 1;
      writeInbox(tx, other, box);
      writeSocial(tx, uid, mine);
      writeSocial(tx, other, theirs);
      return { ok: true, kindness: mine.kindness, level: levelOf(f.points ?? 0) };
    });
  }

  buy(uid: string, item: unknown, now: number):
    Promise<{ ok: true; kindness: number; owned: string[] } | Refused<'unknown' | 'poor'>> {
    return this.store.run(async (tx): Promise<{ ok: true; kindness: number; owned: string[] } | Refused<'unknown' | 'poor'>> => {
      if (typeof item !== 'string' || !Object.prototype.hasOwnProperty.call(KIND_SHOP, item)) {
        return { ok: false, reason: 'unknown' };
      }
      const mine = await readSocial(tx, uid, now);
      const owned = mine.owned ?? [];
      // Already owned: a retry whose answer was lost.
      if (owned.includes(item)) return { ok: true, kindness: mine.kindness ?? 0, owned };
      if ((mine.kindness ?? 0) < KIND_SHOP[item]) return { ok: false, reason: 'poor' };
      mine.kindness = (mine.kindness ?? 0) - KIND_SHOP[item];
      mine.owned = [...owned, item];
      writeSocial(tx, uid, mine);
      return { ok: true, kindness: mine.kindness, owned: mine.owned };
    });
  }

  // ------------------------------------------------------------ visits

  /** The phone's picture of its own town: buildings and looks, no person. */
  putTown(uid: string, raw: unknown, now: number): Promise<Refused<'bad' | 'too-soon'> | { ok: true }> {
    return this.store.run(async (tx): Promise<Refused<'bad' | 'too-soon'> | { ok: true }> => {
      if (typeof raw !== 'string' || Buffer.byteLength(raw) > TOWN_MAX || !isObject(raw)) return { ok: false, reason: 'bad' };
      const t = await tx.get('towns', uid);
      if (now - num(t?.at) < TOWN_EVERY_MS) return { ok: false, reason: 'too-soon' };
      tx.set('towns', uid, { ...(t ?? {}), data: raw, at: now });
      return { ok: true };
    });
  }

  visit(uid: string, other: unknown, now: number): Promise<
    { ok: true; card: Card; town: string | null; sparkles: number; sparkled: boolean; watered: boolean; friends: boolean }
    | Refused<'closed'>> {
    return this.store.run(async (tx) => {
      const v = await this.door(tx, uid, other, now);
      if (!v) return { ok: false as const, reason: 'closed' as const };
      const today = dayOf(now);
      return {
        ok: true as const,
        card: toCard(v.other, v.profile, now),
        town: (v.town.data as string | undefined) ?? null,
        sparkles: num(v.town.sparkles),
        sparkled: sparkDays(v.town)[uid] === today,
        watered: v.mine.friends[v.other]?.waterDay === today,
        friends: !!v.mine.friends[v.other],
      };
    });
  }

  /** A like for a town: one a day from each visitor. */
  sparkle(uid: string, other: unknown, now: number):
    Promise<{ ok: true; sparkles: number } | Refused<'closed'>> {
    return this.store.run(async (tx) => {
      const v = await this.door(tx, uid, other, now);
      if (!v) return { ok: false as const, reason: 'closed' as const };
      const today = dayOf(now);
      const days = Object.fromEntries(Object.entries(sparkDays(v.town)).filter(([, d]) => d === today));
      const sparkles = num(v.town.sparkles);
      if (days[uid] === today) return { ok: true as const, sparkles };
      const me = await tx.get('profiles', uid);
      days[uid] = today;
      tx.set('towns', v.other, {
        ...v.town, sparkles: sparkles + 1, sparkDay: days, visitors: withVisitor(v.town, uid, me, 'sparkle', now),
      });
      return { ok: true as const, sparkles: sparkles + 1 };
    });
  }

  /** Waters a friend's Dream Tree: a little for them, a little for you. */
  water(uid: string, other: unknown, now: number):
    Promise<{ ok: true; level: number } | Refused<'closed' | 'done'>> {
    return this.store.run(async (tx): Promise<{ ok: true; level: number } | Refused<'closed' | 'done'>> => {
      const v = await this.door(tx, uid, other, now);
      const f = v?.mine.friends[v.other];
      if (!v || !f || !v.theirs.friends[uid]) return { ok: false, reason: 'closed' };
      const today = dayOf(now);
      if (f.waterDay === today) return { ok: false, reason: 'done' };
      const me = await tx.get('profiles', uid);
      const theirBox = await readInbox(tx, v.other);
      const myBox = await readInbox(tx, uid);
      // Three wait at most; the visit still counts for the friendship.
      if (theirBox.items.filter((i) => i.kind === 'water').length < WATER_ROOM) {
        put(theirBox, {
          id: `water-${uid}-${today}`, kind: 'water', at: now, from: (me?.name as string | undefined) ?? '', minutes: 6,
        });
        writeInbox(tx, v.other, theirBox);
      }
      put(myBox, { id: `watered-${v.other}-${today}`, kind: 'thanks', at: now, minutes: 2 });
      writeInbox(tx, uid, myBox);
      f.waterDay = today;
      closer(uid, v.mine, v.other, v.theirs);
      writeSocial(tx, uid, v.mine);
      writeSocial(tx, v.other, v.theirs);
      tx.set('towns', v.other, { ...v.town, visitors: withVisitor(v.town, uid, me, 'water', now) });
      return { ok: true, level: levelOf(f.points ?? 0) };
    });
  }

  /** Who came by lately, without anyone now blocked. */
  visitors(uid: string, now: number): Promise<{ sparkles: number; visitors: Visitor[] }> {
    return this.store.run(async (tx) => {
      const t = await tx.get('towns', uid);
      const mine = await readSocial(tx, uid, now);
      const list = ((t?.visitors as Visitor[] | undefined) ?? [])
        .filter((v) => now - v.at < VISITOR_DAYS * DAY_MS && !(v.uid in mine.blocked));
      // Whoever deleted their account since then isn't shown any more.
      const there = new Set<string>();
      for (const id of new Set(list.map((v) => v.uid))) if (await tx.get('profiles', id)) there.add(id);
      return { sparkles: num(t?.sparkles), visitors: list.filter((v) => there.has(v.uid)) };
    });
  }

  /** The town of a friend, as far as this player may enter. */
  private async door(tx: Tx, uid: string, other: unknown, now: number): Promise<
    { other: string; mine: SocialDoc; theirs: SocialDoc; profile: Doc; town: Doc } | null> {
    if (!isUid(other) || other === uid) return null;
    const mine = await readSocial(tx, uid, now);
    const theirs = await readSocial(tx, other, now);
    if (isApart(mine, uid, theirs, other)) return null;
    const profile = await tx.get('profiles', other);
    if (!profile) return null;
    // Friends, clanmates, and whoever plays in the same league group.
    if (!mine.friends[other]) {
      const me = await tx.get('profiles', uid);
      const mates = typeof me?.clan === 'string' && me.clan === profile.clan;
      const group = mates ? null : (await tx.get('rank', uid))?.group;
      if (!mates && (typeof group !== 'string' || (await tx.get('rank', other))?.group !== group)) return null;
    }
    return { other, mine, theirs, profile, town: (await tx.get('towns', other)) ?? {} };
  }
}

export interface Visitor {
  uid: string;
  name: string;
  avatar: string;
  did: 'sparkle' | 'water';
  at: number;
}

const num = (v: unknown): number => (typeof v === 'number' && Number.isFinite(v) ? v : 0);
const sparkDays = (t: Doc): Record<string, number> => (t.sparkDay as Record<string, number> | undefined) ?? {};
export const giftsFor = (points: number): number => (levelOf(points) >= 3 ? 2 : 1);

function isWeekend(now: number): boolean {
  const d = new Date(now).getUTCDay();
  return d === 0 || d === 6;
}

function isObject(text: string): boolean {
  try {
    const v: unknown = JSON.parse(text);
    return typeof v === 'object' && v !== null && !Array.isArray(v);
  } catch {
    return false;
  }
}

/** One more point of friendship, the same on both sides. */
function closer(a: string, sa: SocialDoc, b: string, sb: SocialDoc): void {
  const points = Math.max(sa.friends[b].points ?? 0, sb.friends[a].points ?? 0) + 1;
  sa.friends[b].points = points;
  sb.friends[a].points = points;
}

function withVisitor(town: Doc, uid: string, me: Doc | null, did: Visitor['did'], now: number): Visitor[] {
  const v: Visitor = { uid, name: (me?.name as string) ?? '', avatar: (me?.avatar as string) ?? '', did, at: now };
  return [v, ...((town.visitors as Visitor[] | undefined) ?? [])].slice(0, VISITORS);
}

export type { InboxItem };
