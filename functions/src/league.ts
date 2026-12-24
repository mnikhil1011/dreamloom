import { clanScore, readClanOf, type ClanDoc } from './clans';
import { DAY_MS, dayOf, put, readInbox, readSocial, toCard, writeInbox, type Card } from './social';
import type { Doc, Store, Tx } from './store';

/**
 * The weekly Dream League (1.7 plan, S6).
 *
 * The phone sends running totals of what was done by hand (missions,
 * dives...). The server pays points for what they grew by since last
 * time, so a call that is lost or repeated changes nothing.
 *
 *   rank/{uid}        tier, week and group (the last one played in),
 *                     settled, totals, day/dayPoints, hour/hourPoints, hot
 *   leagues/{group}   week, tier, seats: [{uid, points, at}] (at most 20)
 *   leagueOpen/{key}  which group of a week and tier still has room
 *
 * Nothing runs on a clock: a finished week is settled when its player comes
 * back. Empty seats are played by Dreamfolk, worked out from the group's
 * name and the hour, never stored, and marked as what they are.
 */
export const SEATS = 20;
export const TIERS = ['pillow', 'lantern', 'moon', 'star', 'aurora', 'dawn'];
export const POINTS: Record<string, number> = {
  missions: 10, orders: 8, dives: 8, trips: 4, harvests: 6, caravans: 8,
};
/** Most of one thing that counts in one call: a hand can't do more. */
export const MOST_AT_ONCE = 40;
export const HOUR_CAP = 90;
export const DAY_CAP = 240;
/** Calls that ran into the hour's limit before a player plays apart. */
export const HOT = 12;
/** What a busy Dreamfolk makes in a week, by tier. */
export const PACE = [140, 280, 430, 600, 800, 1000];
export const UP = 5;
export const DOWN = 3;
/** Stars for taking part, by tier; more for the first places. */
export const CHEST = [10, 15, 20, 30, 40, 50];

export const weekOf = (now: number): number => Math.floor((dayOf(now) + 3) / 7);
/** Monday 00:00 UTC. */
export const weekStart = (week: number): number => (week * 7 - 3) * DAY_MS;

interface Seat {
  uid: string;
  points: number;
  at: number;
}

export interface Row {
  uid: string | null;
  name: string;
  avatar: string;
  points: number;
  me: boolean;
  /** Played by the game, not by a person. */
  folk: boolean;
  zone: 'up' | 'stay' | 'down';
  /** Of a person. */
  card?: Card;
}

export interface LeagueView {
  week: number;
  endsAt: number;
  tier: number;
  /** Empty until the first point of the week. */
  rows: Row[];
  points: number;
  today: number;
  dayCap: number;
  /** Points a place among the first five needs to move up. */
  toMoveUp: number;
  /** The tier of the clan's chest these points just opened. */
  chestTier?: number;
}

const FOLK = [
  'Minna Moondust', 'Oru the Owl', 'Tilly Tidepool', 'Bram Lampkeeper', 'Suri Starling', 'Pim Pillowfort',
  'Nell Nightingale', 'Koto Cloudhopper', 'Wendel Woolly', 'Ila Inkwell', 'Dov Drowsy', 'Mira Mothwing', 'Juno Jarlight',
  'Tamsin Teacup', 'Ollo Otterby', 'Fenna Featherbed', 'Rook Rainwhistle', 'Lumi Lullaby', 'Zeno Zephyr', 'Hana Hush',
];
const CAPS = ['cap_rose', 'cap_sky', 'cap_mint', 'cap_plum', 'cap_sun', 'cap_coral', 'cap_teal', 'cap_cloud'];

const num = (v: unknown): number => (typeof v === 'number' && Number.isFinite(v) ? v : 0);

/** The same number from 0 to 1 for the same words, always. */
export function dice(words: string): number {
  let h = 2166136261;
  for (let i = 0; i < words.length; i++) h = Math.imul(h ^ words.charCodeAt(i), 16777619);
  h = Math.imul(h ^ (h >>> 15), 2246822507);
  h = Math.imul(h ^ (h >>> 13), 3266489909);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}

/** Dreamfolk for the seats nobody took, with their points so far. */
function folkOf(group: string, week: number, tier: number, count: number, now: number): Row[] {
  const gone = Math.max(0, Math.min(7, (now - weekStart(week)) / DAY_MS));
  const start = Math.floor(dice(group) * FOLK.length);
  return Array.from({ length: count }, (_, i) => {
    const goal = PACE[tier] * (0.1 + 0.95 * dice(`${group}/${i}`));
    let points = 0;
    for (let d = 0; d < 7; d++) {
      // Each of them has livelier and lazier days, and plays by day.
      const share = (0.4 + 1.2 * dice(`${group}/${i}/${d}`)) / 7;
      points += goal * share * Math.max(0, Math.min(1, (gone - d - 0.25) / 0.6));
    }
    return {
      uid: null,
      name: FOLK[(start + i) % FOLK.length],
      avatar: CAPS[Math.floor(dice(`${group}/${i}/cap`) * CAPS.length)],
      points: Math.floor(points),
      me: false,
      folk: true,
      zone: 'stay' as const,
    };
  });
}

export const toMoveUp = (tier: number): number => Math.round(PACE[tier] * 0.4);

/**
 * Everybody in order with who moves where. Going up takes one of the first
 * five places among people (Dreamfolk never stand in the way) and a fair
 * week of play; the last three of all twenty go down.
 */
export function standings(
  group: string, week: number, tier: number, seats: Seat[], me: string, now: number,
  look: (uid: string) => { name: string; avatar: string; card?: Card },
): Row[] {
  const people = seats.map((s): Row & { at: number } => ({
    uid: s.uid, ...look(s.uid), points: s.points, me: s.uid === me, folk: false, zone: 'stay', at: s.at,
  }));
  const rows = [...people, ...folkOf(group, week, tier, SEATS - seats.length, now).map((f) => ({ ...f, at: Infinity }))];
  // Level points: whoever got there first.
  rows.sort((a, b) => b.points - a.points || a.at - b.at || a.name.localeCompare(b.name));
  let real = 0;
  return rows.map(({ at: _at, ...r }, i) => {
    if (r.folk) return r;
    real++;
    if (real <= UP && r.points >= toMoveUp(tier)) return { ...r, zone: 'up' };
    if (i >= SEATS - DOWN && tier > 0) return { ...r, zone: 'down' };
    return r;
  });
}

export class League {
  constructor(private readonly store: Store) {}

  /**
   * Points for what was done since the last call, for the league and the
   * clan's chest, and how the week stands.
   */
  score(uid: string, raw: unknown, now: number): Promise<LeagueView> {
    return this.store.run(async (tx) => {
      const rank = (await tx.get('rank', uid)) ?? {};
      const week = weekOf(now);
      const totals: Record<string, number> = {};
      const before = rank.totals as Record<string, number> | undefined;
      let earned = 0;
      for (const [k, worth] of Object.entries(POINTS)) {
        const v = raw && typeof raw === 'object' ? Math.floor(num((raw as Doc)[k])) : 0;
        totals[k] = Math.max(0, Math.min(v, 1e9));
        // The first call only sets the mark; a smaller total is a new or
        // older save, which starts from there again.
        if (before) earned += Math.min(MOST_AT_ONCE, Math.max(0, totals[k] - num(before[k]))) * worth;
      }
      const day = dayOf(now);
      const hour = Math.floor(now / 3600_000);
      const dayPoints = rank.day === day ? num(rank.dayPoints) : 0;
      const hourPoints = rank.hour === hour ? num(rank.hourPoints) : 0;
      const gained = Math.max(0, Math.min(earned, HOUR_CAP - hourPoints, DAY_CAP - dayPoints));
      const hot = num(rank.hot) + (earned > HOUR_CAP - hourPoints ? 1 : 0);

      // ---- reads
      const old = typeof rank.group === 'string' && rank.week !== week ? await tx.get('leagues', rank.group) : null;
      const box = old && !rank.settled ? await readInbox(tx, uid) : null;
      let tier = num(rank.tier);
      let settledRow: { place: number; zone: Row['zone'] } | null = null;
      if (old && box) {
        const seats = old.seats as Seat[];
        const rows = standings(rank.group as string, num(rank.week), tier, seats, uid, weekStart(num(rank.week) + 1), noLook);
        const i = rows.findIndex((r) => r.me);
        if (i >= 0 && rows[i].points > 0) settledRow = { place: i + 1, zone: rows[i].zone };
      }
      const cameTier = tier;
      if (settledRow?.zone === 'up') tier = Math.min(TIERS.length - 1, tier + 1);
      if (settledRow?.zone === 'down') tier -= 1;
      // Weeks away cost one tier at most, however many they were.
      if (typeof rank.week === 'number' && week - rank.week > 1) tier -= 1;
      tier = Math.max(0, tier);

      let group = rank.week === week ? (rank.group as string | undefined) : undefined;
      let seats: Seat[] = [];
      let open: { key: string; doc: Doc } | null = null;
      if (group) {
        seats = ((await tx.get('leagues', group))?.seats as Seat[] | undefined) ?? [];
      } else if (gained > 0) {
        const key = `${week}-${tier}${hot >= HOT ? '-apart' : ''}`;
        const o = await tx.get('leagueOpen', key);
        let n = num(o?.n);
        const g = await tx.get('leagues', `${key}-${n}`);
        seats = (g?.seats as Seat[] | undefined) ?? [];
        if (seats.length >= SEATS) {
          n += 1;
          seats = [];
        }
        group = `${key}-${n}`;
        open = { key, doc: { n } };
      }
      const clan = gained > 0 ? await readClanOf(tx, uid) : null;
      const view = await this.view(tx, uid, group, week, tier, withPoints(seats, uid, gained, now), now);

      // ---- writes
      if (settledRow && box) {
        const { place } = settledRow;
        const share = place === 1 ? 2 : place <= 3 ? 1.5 : place <= 10 ? 1.2 : 1;
        put(box, {
          id: `league-${num(rank.week)}`, kind: 'league', at: now, stars: Math.round(CHEST[cameTier] * share),
          tier: cameTier, place, zone: settledRow.zone,
        });
        writeInbox(tx, uid, box);
        if (place <= 3) tx.update('profiles', uid, { frame: { week, place } });
      }
      if (group && gained > 0) {
        tx.set('leagues', group, { week, tier, seats: withPoints(seats, uid, gained, now) });
        if (open) tx.set('leagueOpen', open.key, open.doc);
      }
      const chestTier = clan && gained > 0 ? clanScore(tx, clan as { id: string; doc: ClanDoc }, uid, gained, now) : 0;
      const next: Doc = {
        tier, totals, hot,
        day, dayPoints: dayPoints + gained, hour, hourPoints: hourPoints + gained,
      };
      if (group) Object.assign(next, { week, group, settled: false });
      else if (rank.week !== undefined) Object.assign(next, { week: rank.week, group: rank.group, settled: true });
      // Weeks away are counted once: until the next point the old week stays
      // on file, already paid and already paid for.
      if (!group && typeof rank.week === 'number') next.week = Math.max(rank.week, week - 1);
      tx.set('rank', uid, next);
      return { ...view, today: dayPoints + gained, ...(chestTier ? { chestTier } : {}) };
    });
  }

  private async view(tx: Tx, uid: string, group: string | undefined, week: number, tier: number, seats: Seat[], now: number):
    Promise<LeagueView> {
    const base = {
      week, endsAt: weekStart(week + 1), tier, rows: [] as Row[], points: 0, today: 0, dayCap: DAY_CAP, toMoveUp: toMoveUp(tier),
    };
    if (!group) return base;
    const social = await readSocial(tx, uid, now);
    const looks = new Map<string, { name: string; avatar: string; card: Card }>();
    for (const s of seats) {
      const p = await tx.get('profiles', s.uid);
      const hidden = Object.prototype.hasOwnProperty.call(social.blocked, s.uid);
      const card = toCard(s.uid, hidden || !p ? {} : p, now);
      looks.set(s.uid, { name: card.name, avatar: card.avatar, card });
    }
    const rows = standings(group, week, tier, seats, uid, now, (id) => looks.get(id) ?? noLook());
    return { ...base, rows, points: rows.find((r) => r.me)?.points ?? 0 };
  }
}

const noLook = (): { name: string; avatar: string } => ({ name: '', avatar: '' });

function withPoints(seats: Seat[], uid: string, gained: number, now: number): Seat[] {
  const mine = seats.find((s) => s.uid === uid);
  if (gained <= 0 || (!mine && seats.length >= SEATS)) return seats;
  return mine
    ? seats.map((s) => (s === mine ? { uid, points: s.points + gained, at: now } : s))
    : [...seats, { uid, points: gained, at: now }];
}
