import { checkName, isClean, type NameProblem } from './filter';
import type { Random } from './invites';
import { weekOf } from './league';
import {
  SETTLED_LEVEL,
  DAY_MS, isUid, moreWords, put, readInbox, readSocial, toCard, writeInbox, writeSocial, type Card, type Refused,
} from './social';
import type { Doc, Store, Tx } from './store';

/**
 * Clans (1.7 plan, S7): a name, an emblem, up to 30 members, a chest that
 * everybody's league points fill, and help with island materials.
 *
 *   clans/{id}       the whole clan in one document
 *   clanlist/all     what the search shows of every clan with room
 *   profiles/{uid}   clan (its id)
 *   players/{uid}    clanWeek (left a clan that week), helpAt
 *
 * As with the league nothing runs on a clock: a new week, a leader gone
 * for good and old help requests are put right by the next member who
 * looks.
 */
export const MAX_MEMBERS = 30;
export const MAX_COLEADERS = 3;
export const ABOUT_MAX = 80;
export const AWAY_DAYS = 14;
/** Points a member has to bring for each tier of the chest, on average. */
export const CHEST_GOALS = [50, 130, 260];
export const CHEST_STARS = [10, 20, 40];
export const TOP_STARS = 25;
/** Chest tiers a clan needs for each level. */
export const CLAN_LEVELS = [0, 3, 9, 20, 40];
export const HELP_EVERY_MS = 8 * 3600 * 1000;
export const HELP_KEEP_MS = 24 * 3600 * 1000;
/** What can be asked for, and how many a request holds. */
export const HELP: Record<string, number> = { pearl: 5, fruit: 5, sand: 5 };
const LIST_MAX = 200;
/** Clans of players at which Luma's lodges stop taking people in. */
export const ENOUGH_CLANS = 20;

export type Role = 'leader' | 'co' | 'member';
export type Kind = 'open' | 'ask' | 'closed';

interface Member {
  role: Role;
  joined: number;
  seen: number;
}

interface Chest {
  week: number;
  /** Members when the week began and everyone who joined since. */
  size: number;
  /** Tiers reached so far: they stay when somebody joins. */
  tiers: number;
  by: Record<string, number>;
  /** Tiers taken by each. */
  taken: Record<string, number[]>;
}

interface Help {
  id: string;
  uid: string;
  item: string;
  got: Record<string, number>;
  at: number;
}

export interface ClanDoc {
  name: string;
  about: string;
  emblem: { shape: number; color: number; back: number };
  kind: Kind;
  minDawns: number;
  lang: string;
  official: boolean;
  members: Record<string, Member>;
  asking: Record<string, number>;
  xp: number;
  chest: Chest;
  last: Chest | null;
  help: Help[];
}

const num = (v: unknown): number => (typeof v === 'number' && Number.isFinite(v) ? v : 0);
const own = (o: object, k: string): boolean => Object.prototype.hasOwnProperty.call(o, k);
export const clanLevel = (xp: number): number => CLAN_LEVELS.filter((x) => xp >= x).length;
const total = (c: Chest): number => Object.values(c.by).reduce((a, b) => a + b, 0);
export const goalsOf = (c: Chest): number[] => CHEST_GOALS.map((g) => g * Math.max(1, c.size));
const tiersOf = (c: Chest): number => Math.max(num(c.tiers), goalsOf(c).filter((g) => total(c) >= g).length);
const isId = (v: unknown): v is string => typeof v === 'string' && /^[a-z0-9_]{4,40}$/.test(v);
const newChest = (week: number, size: number): Chest => ({ week, size, tiers: 0, by: {}, taken: {} });

const LODGES: Array<[string, string, ClanDoc['emblem']]> = [
  ['house_moon', 'Moon Lodge', { shape: 0, color: 4, back: 3 }],
  ['house_tide', 'Tide Lodge', { shape: 1, color: 1, back: 6 }],
  ['house_star', 'Star Lodge', { shape: 2, color: 0, back: 5 }],
];

/** The clan of [uid], put right for today. */
export async function readClanOf(tx: Tx, uid: string): Promise<{ id: string; doc: ClanDoc } | null> {
  const id = (await tx.get('profiles', uid))?.clan;
  if (typeof id !== 'string') return null;
  const doc = (await tx.get('clans', id)) as unknown as ClanDoc | null;
  return doc && own(doc.members, uid) ? { id, doc } : null;
}

const write = (tx: Tx, id: string, doc: ClanDoc): void => tx.set('clans', id, doc as unknown as Doc);

/** A new week: the full chest moves aside and can still be opened. */
function turn(doc: ClanDoc, now: number): void {
  const week = weekOf(now);
  if (doc.chest.week !== week) {
    doc.last = doc.chest.week === week - 1 ? doc.chest : null;
    doc.chest = newChest(week, Object.keys(doc.members).length);
  }
  doc.help = doc.help.filter((h) => now - h.at < HELP_KEEP_MS);
}

/** Two weeks without the leader: the most active co-leader, else member. */
function handOver(doc: ClanDoc, now: number): void {
  if (doc.official) return;
  const all = Object.entries(doc.members);
  const lead = all.find(([, m]) => m.role === 'leader');
  if (lead && now - lead[1].seen < AWAY_DAYS * DAY_MS) return;
  const next = all
    .filter(([, m]) => m.role !== 'leader' && now - m.seen < AWAY_DAYS * DAY_MS)
    .sort(([a, x], [b, y]) => Number(y.role === 'co') - Number(x.role === 'co')
      || num(doc.chest.by[b]) - num(doc.chest.by[a]) || x.joined - y.joined)[0];
  if (!next) return;
  if (lead) lead[1].role = 'member';
  next[1].role = 'leader';
}

/**
 * League points fill the chest too (called by the league, writes only).
 * Gives the tier they opened, or 0.
 */
export function clanScore(tx: Tx, clan: { id: string; doc: ClanDoc }, uid: string, points: number, now: number): number {
  const { id, doc } = clan;
  turn(doc, now);
  // Someone who left another clan this week starts filling here next week.
  if (doc.members[uid].joined > now) return 0;
  const before = tiersOf(doc.chest);
  doc.chest.by[uid] = num(doc.chest.by[uid]) + points;
  doc.chest.tiers = tiersOf(doc.chest);
  doc.xp += doc.chest.tiers - before;
  doc.members[uid].seen = now;
  write(tx, id, doc);
  return doc.chest.tiers > before ? doc.chest.tiers : 0;
}

export type JoinReason = 'gone' | 'full' | 'closed' | 'in-clan' | 'dawns' | 'asked';

export class Clans {
  constructor(private readonly store: Store, private readonly random: Random = Math.random) {}

  // -------------------------------------------------------- finding one

  /** Clans with room, best fit first: your language, then the liveliest. */
  find(uid: string, data: Doc): Promise<ClanLine[]> {
    return this.store.run(async (tx) => {
      const list = await readList(tx);
      const dawns = num((await tx.get('profiles', uid))?.dawns);
      const words = typeof data.words === 'string' ? data.words.trim().toLowerCase().slice(0, 40) : '';
      const lang = typeof data.lang === 'string' ? data.lang : 'en';
      return Object.values(list)
        .filter((c) => (words ? c.name.toLowerCase().includes(words) : c.kind !== 'closed' && c.count < MAX_MEMBERS))
        .sort((a, b) => Number(b.minDawns <= dawns) - Number(a.minDawns <= dawns)
          || Number(b.lang === lang) - Number(a.lang === lang) || Number(a.official) - Number(b.official) || b.count - a.count)
        .slice(0, 30);
    });
  }

  create(uid: string, data: Doc, now: number):
    Promise<{ ok: true; id: string } | Refused<NameProblem | 'in-clan' | 'dawn' | 'taken' | 'about'>> {
    return this.store.run(async (tx): Promise<{ ok: true; id: string } | Refused<NameProblem | 'in-clan' | 'dawn' | 'taken' | 'about'>> => {
      const words = await moreWords(tx);
      const name = checkName(data.name, words);
      if (!name.ok) return name;
      const me = await tx.get('profiles', uid);
      if (await readClanOf(tx, uid)) return { ok: false, reason: 'in-clan' };
      if (num(me?.dawns) < SETTLED_LEVEL) return { ok: false, reason: 'dawn' };
      const look = settings(data, words);
      if (!look) return { ok: false, reason: 'about' };
      const list = await readList(tx);
      if (Object.values(list).some((c) => c.name.toLowerCase() === name.name.toLowerCase())) return { ok: false, reason: 'taken' };
      let id = '';
      for (let i = 0; i < 12; i++) id += 'abcdefghjkmnpqrstuvwxyz23456789'[Math.floor(this.random() * 31)];
      const doc: ClanDoc = {
        name: name.name, ...look, official: false,
        members: { [uid]: { role: 'leader', joined: now, seen: now } },
        asking: {}, xp: 0, chest: newChest(weekOf(now), 1), last: null, help: [],
      };
      write(tx, id, doc);
      tx.update('profiles', uid, { clan: id });
      writeList(tx, list, id, doc);
      return { ok: true, id };
    });
  }

  /** Joins an open clan, or asks one that wants to be asked. */
  join(uid: string, id: unknown, now: number): Promise<{ ok: true; joined: boolean } | Refused<JoinReason>> {
    return this.store.run(async (tx): Promise<{ ok: true; joined: boolean } | Refused<JoinReason>> => {
      const doc = isId(id) ? ((await tx.get('clans', id)) as unknown as ClanDoc | null) : null;
      if (!doc || !isId(id)) return { ok: false, reason: 'gone' };
      const now_ = await readClanOf(tx, uid);
      if (now_) return now_.id === id ? { ok: true, joined: true } : { ok: false, reason: 'in-clan' };
      if (Object.keys(doc.members).length >= MAX_MEMBERS) return { ok: false, reason: 'full' };
      if (doc.kind === 'closed') return { ok: false, reason: 'closed' };
      if (num((await tx.get('profiles', uid))?.dawns) < doc.minDawns) return { ok: false, reason: 'dawns' };
      if (doc.kind === 'ask') {
        if (own(doc.asking, uid)) return { ok: false, reason: 'asked' };
        doc.asking = Object.fromEntries([...Object.entries(doc.asking).slice(-29), [uid, now]]);
        write(tx, id, doc);
        return { ok: true, joined: false };
      }
      const player = await tx.get('players', uid);
      const list = await readList(tx);
      this.enter(tx, uid, id, doc, player, list, now);
      return { ok: true, joined: true };
    });
  }

  /** One tap to a clan with people in it, or to one of Luma's lodges. */
  quickJoin(uid: string, data: Doc, now: number): Promise<{ ok: true; joined: boolean } | Refused<JoinReason>> {
    return this.store.run(async (tx): Promise<{ ok: true; joined: boolean } | Refused<JoinReason>> => {
      if (await readClanOf(tx, uid)) return { ok: false, reason: 'in-clan' };
      const list = await readList(tx);
      const dawns = num((await tx.get('profiles', uid))?.dawns);
      const player = await tx.get('players', uid);
      const lang = typeof data.lang === 'string' ? data.lang : 'en';
      const open = Object.values(list)
        .filter((c) => c.kind === 'open' && c.count < MAX_MEMBERS && c.minDawns <= dawns);
      const players = Object.values(list).filter((c) => !c.official).length;
      const best = open
        .filter((c) => !c.official || players < ENOUGH_CLANS)
        .sort((a, b) => Number(b.lang === lang) - Number(a.lang === lang) || b.count - a.count)[0];
      if (best) {
        const doc = (await tx.get('clans', best.id)) as unknown as ClanDoc | null;
        if (!doc || Object.keys(doc.members).length >= MAX_MEMBERS) return { ok: false, reason: 'full' };
        this.enter(tx, uid, best.id, doc, player, list, now);
        return { ok: true, joined: true };
      }
      // A new lodge: the first of the three with no room left (or none).
      const n = Object.values(list).filter((c) => c.official).length;
      const [base, name, emblem] = LODGES[n % LODGES.length];
      const round = Math.floor(n / LODGES.length);
      const id = round === 0 ? base : `${base}_${round + 1}`;
      const doc: ClanDoc = {
        name: round === 0 ? name : `${name} ${round + 1}`, about: 'Luma keeps a warm place for everyone.', emblem,
        kind: 'open', minDawns: 0, lang, official: true, members: {}, asking: {}, xp: 0, chest: newChest(weekOf(now), 0),
        last: null, help: [],
      };
      this.enter(tx, uid, id, doc, player, list, now);
      return { ok: true, joined: true };
    });
  }

  private enter(tx: Tx, uid: string, id: string, doc: ClanDoc, player: Doc | null, list: List, now: number): void {
    turn(doc, now);
    // Fills this chest from the next week on if another was left this week.
    const wait = player?.clanWeek === weekOf(now);
    if (!wait) doc.chest.size = Math.max(doc.chest.size, Object.keys(doc.members).length + 1);
    doc.members[uid] = {
      role: Object.keys(doc.members).length === 0 && !doc.official ? 'leader' : 'member',
      joined: wait ? nextWeek(now) : now, seen: now,
    };
    delete doc.asking[uid];
    write(tx, id, doc);
    tx.update('profiles', uid, { clan: id });
    writeList(tx, list, id, doc);
  }

  // ------------------------------------------------------------- inside

  view(uid: string, now: number): Promise<ClanView | null> {
    return this.store.run(async (tx) => {
      const c = await readClanOf(tx, uid);
      if (!c) return null;
      const { id, doc } = c;
      const blocked = (await readSocial(tx, uid, now)).blocked;
      const seen = JSON.stringify(doc);
      turn(doc, now);
      doc.members[uid].seen = now;
      handOver(doc, now);
      const mine = doc.members[uid].role;
      const cards = new Map<string, Card>();
      const wanted = [...Object.keys(doc.members), ...(mine === 'member' ? [] : Object.keys(doc.asking))];
      for (const m of wanted) {
        const p = await tx.get('profiles', m);
        if (p) cards.set(m, own(blocked, m) ? { ...toCard(m, {}, now), away: 0 } : toCard(m, p, now));
      }
      const chest = (k: Chest | null): ChestView | null => k && {
        points: total(k), goals: goalsOf(k), tiers: tiersOf(k), mine: num(k.by[uid]), taken: k.taken[uid] ?? [],
        top: Object.entries(k.by).sort((a, b) => b[1] - a[1]).slice(0, 3).map(([u]) => u),
      };
      if (JSON.stringify(doc) !== seen) write(tx, id, doc);
      return {
        id, name: doc.name, about: doc.about, emblem: doc.emblem, kind: doc.kind, minDawns: doc.minDawns, lang: doc.lang,
        official: doc.official, role: mine, level: clanLevel(doc.xp), xp: doc.xp,
        next: CLAN_LEVELS[clanLevel(doc.xp)] ?? null,
        members: Object.entries(doc.members)
          .filter(([m]) => cards.has(m))
          .map(([m, d]) => ({ ...cards.get(m)!, role: d.role, points: num(doc.chest.by[m]) }))
          .sort((a, b) => b.points - a.points),
        asking: mine === 'member' ? [] : Object.keys(doc.asking).flatMap((m) => cards.get(m) ?? []),
        chest: chest(doc.chest)!, last: chest(doc.last),
        help: doc.help.filter((h) => !own(blocked, h.uid)).map((h) => ({
          id: h.id, uid: h.uid, name: cards.get(h.uid)?.name ?? '', item: h.item, need: HELP[h.item],
          got: Object.values(h.got).reduce((a, b) => a + b, 0), gave: num(h.got[uid]), at: h.at,
        })),
      };
    });
  }

  leave(uid: string, now: number): Promise<{ ok: true }> {
    return this.store.run(async (tx) => {
      const c = await readClanOf(tx, uid);
      if (c) await this.takeOut(tx, c, uid, now);
      return { ok: true as const };
    });
  }

  private async takeOut(tx: Tx, c: { id: string; doc: ClanDoc }, uid: string, now: number): Promise<void> {
    const { id, doc } = c;
    const list = await readList(tx);
    const led = doc.members[uid].role === 'leader';
    delete doc.members[uid];
    doc.help = doc.help.filter((h) => h.uid !== uid);
    if (Object.keys(doc.members).length === 0 && !doc.official) {
      tx.delete('clans', id);
      tx.delete('rooms', `clan_${id}`);
      delete list[id];
      tx.set('clanlist', 'all', { clans: list });
    } else {
      if (led) handOver(doc, now);
      // Everybody away for weeks: the longest member keeps the key.
      if (led && !Object.values(doc.members).some((m) => m.role === 'leader')) {
        Object.values(doc.members).sort((a, b) => a.joined - b.joined)[0].role = 'leader';
      }
      write(tx, id, doc);
      writeList(tx, list, id, doc);
    }
    tx.update('profiles', uid, { clan: null });
    tx.update('players', uid, { clanWeek: weekOf(now) });
  }

  /** Leader and co-leaders: say yes or no to someone who asked. */
  answer(uid: string, other: unknown, yes: unknown, now: number): Promise<{ ok: true } | Refused<'no' | 'gone' | 'full'>> {
    return this.store.run(async (tx): Promise<{ ok: true } | Refused<'no' | 'gone' | 'full'>> => {
      const c = await readClanOf(tx, uid);
      if (!c || c.doc.members[uid].role === 'member') return { ok: false, reason: 'no' };
      if (!isUid(other) || !own(c.doc.asking, other)) return { ok: false, reason: 'gone' };
      const elsewhere = await readClanOf(tx, other);
      const player = await tx.get('players', other);
      const list = await readList(tx);
      if (yes !== true || elsewhere) {
        delete c.doc.asking[other];
        write(tx, c.id, c.doc);
        return elsewhere && yes === true ? { ok: false, reason: 'gone' } : { ok: true };
      }
      if (Object.keys(c.doc.members).length >= MAX_MEMBERS) return { ok: false, reason: 'full' };
      this.enter(tx, other, c.id, c.doc, player, list, now);
      return { ok: true };
    });
  }

  /** Takes a member out: a leader anyone, a co-leader members only. */
  remove(uid: string, other: unknown, now: number): Promise<{ ok: true } | Refused<'no'>> {
    return this.store.run(async (tx): Promise<{ ok: true } | Refused<'no'>> => {
      const c = await readClanOf(tx, uid);
      if (!c || !isUid(other) || other === uid || !own(c.doc.members, other)) return { ok: false, reason: 'no' };
      if (!above(c.doc.members[uid].role, c.doc.members[other].role)) return { ok: false, reason: 'no' };
      await this.takeOut(tx, c, other, now);
      return { ok: true };
    });
  }

  /** The leader makes co-leaders, takes it back, or hands the clan on. */
  setRole(uid: string, other: unknown, role: unknown): Promise<{ ok: true } | Refused<'no' | 'enough'>> {
    return this.store.run(async (tx): Promise<{ ok: true } | Refused<'no' | 'enough'>> => {
      const c = await readClanOf(tx, uid);
      if (!c || c.doc.members[uid].role !== 'leader' || !isUid(other) || other === uid || !own(c.doc.members, other)
        || (role !== 'leader' && role !== 'co' && role !== 'member')) return { ok: false, reason: 'no' };
      const cos = Object.entries(c.doc.members).filter(([u, m]) => m.role === 'co' && u !== other).length;
      if (role === 'co' && cos >= MAX_COLEADERS) return { ok: false, reason: 'enough' };
      c.doc.members[other].role = role;
      if (role === 'leader') c.doc.members[uid].role = cos < MAX_COLEADERS ? 'co' : 'member';
      write(tx, c.id, c.doc);
      return { ok: true };
    });
  }

  edit(uid: string, data: Doc): Promise<{ ok: true } | Refused<'no' | 'about'>> {
    return this.store.run(async (tx): Promise<{ ok: true } | Refused<'no' | 'about'>> => {
      const c = await readClanOf(tx, uid);
      if (!c || c.doc.members[uid].role !== 'leader') return { ok: false, reason: 'no' };
      const look = settings(data, await moreWords(tx));
      if (!look) return { ok: false, reason: 'about' };
      const list = await readList(tx);
      const doc = { ...c.doc, ...look };
      write(tx, c.id, doc);
      writeList(tx, list, c.id, doc);
      return { ok: true };
    });
  }

  // -------------------------------------------------------------- chest

  /** Every tier reached and not taken yet, of this week or the last. */
  openChest(uid: string, last: unknown, now: number): Promise<{ ok: true; stars: number } | Refused<'nothing'>> {
    return this.store.run(async (tx): Promise<{ ok: true; stars: number } | Refused<'nothing'>> => {
      const c = await readClanOf(tx, uid);
      if (!c) return { ok: false, reason: 'nothing' };
      turn(c.doc, now);
      const chest = last === true ? c.doc.last : c.doc.chest;
      if (!chest || num(chest.by[uid]) < 1) return { ok: false, reason: 'nothing' };
      const had = chest.taken[uid] ?? [];
      const fresh = Array.from({ length: tiersOf(chest) }, (_, i) => i + 1).filter((t) => !had.includes(t));
      let stars = fresh.reduce((a, t) => a + CHEST_STARS[t - 1], 0);
      const top = Object.entries(chest.by).sort((a, b) => b[1] - a[1]).slice(0, 3).some(([u]) => u === uid);
      // The three who brought most are thanked when the week is over.
      if (last === true && top && !had.includes(0) && tiersOf(chest) > 0) {
        fresh.push(0);
        stars += TOP_STARS;
      }
      if (fresh.length === 0) return { ok: false, reason: 'nothing' };
      const box = await readInbox(tx, uid);
      chest.taken[uid] = [...had, ...fresh];
      put(box, { id: `chest-${c.id}-${chest.week}-${fresh.join('')}`, kind: 'chest', at: now, stars });
      writeInbox(tx, uid, box);
      write(tx, c.id, c.doc);
      return { ok: true, stars };
    });
  }

  // --------------------------------------------------------------- help

  askHelp(uid: string, item: unknown, now: number): Promise<{ ok: true } | Refused<'no' | 'too-soon'>> {
    return this.store.run(async (tx): Promise<{ ok: true } | Refused<'no' | 'too-soon'>> => {
      const c = await readClanOf(tx, uid);
      if (!c || typeof item !== 'string' || !own(HELP, item)) return { ok: false, reason: 'no' };
      const player = await tx.get('players', uid);
      // Level 3 clans ask twice as often.
      const every = clanLevel(c.doc.xp) >= 3 ? HELP_EVERY_MS / 2 : HELP_EVERY_MS;
      if (now - num(player?.helpAt) < every) return { ok: false, reason: 'too-soon' };
      turn(c.doc, now);
      c.doc.help = [...c.doc.help.filter((h) => h.uid !== uid), { id: `${uid}-${now}`, uid, item, got: {}, at: now }];
      write(tx, c.id, c.doc);
      tx.update('players', uid, { helpAt: now });
      return { ok: true };
    });
  }

  /** Gives one; each clanmate up to two to a request. */
  giveHelp(uid: string, id: unknown, now: number):
    Promise<{ ok: true; item: string; kindness: number } | Refused<'gone' | 'enough'>> {
    return this.store.run(async (tx): Promise<{ ok: true; item: string; kindness: number } | Refused<'gone' | 'enough'>> => {
      const c = await readClanOf(tx, uid);
      if (!c) return { ok: false, reason: 'gone' };
      turn(c.doc, now);
      const h = c.doc.help.find((x) => x.id === id);
      if (!h || h.uid === uid) return { ok: false, reason: 'gone' };
      if (num(h.got[uid]) >= 2) return { ok: false, reason: 'enough' };
      const mine = await readSocial(tx, uid, now);
      const box = await readInbox(tx, h.uid);
      const me = await tx.get('profiles', uid);
      h.got[uid] = num(h.got[uid]) + 1;
      const got = Object.values(h.got).reduce((a, b) => a + b, 0);
      if (got >= HELP[h.item]) c.doc.help = c.doc.help.filter((x) => x !== h);
      put(box, {
        id: `help-${h.id}-${got}`, kind: 'help', at: now, item: h.item, from: (me?.name as string | undefined) ?? '',
      });
      mine.kindness = num(mine.kindness) + 1;
      write(tx, c.id, c.doc);
      writeInbox(tx, h.uid, box);
      writeSocial(tx, uid, mine);
      return { ok: true, item: h.item, kindness: mine.kindness };
    });
  }
}

const nextWeek = (now: number): number => ((weekOf(now) + 1) * 7 - 3) * DAY_MS;
const above = (a: Role, b: Role): boolean => (a === 'leader' && b !== 'leader') || (a === 'co' && b === 'member');

function settings(data: Doc, words: string[]): Pick<ClanDoc, 'about' | 'emblem' | 'kind' | 'minDawns' | 'lang'> | null {
  const about = typeof data.about === 'string' ? data.about.normalize('NFC').trim().replace(/\s+/g, ' ') : '';
  if ([...about].length > ABOUT_MAX || !isClean(about, words)) return null;
  const e = (data.emblem ?? {}) as Doc;
  const pick = (v: unknown): number => Math.max(0, Math.min(7, Math.floor(num(v))));
  return {
    about,
    emblem: { shape: pick(e.shape), color: pick(e.color), back: pick(e.back) },
    kind: data.kind === 'ask' || data.kind === 'closed' ? data.kind : 'open',
    minDawns: Math.max(0, Math.min(60, Math.floor(num(data.minDawns)))),
    lang: typeof data.lang === 'string' && /^[a-z]{2}$/.test(data.lang) ? data.lang : 'en',
  };
}

export interface ClanLine {
  id: string;
  name: string;
  about: string;
  emblem: ClanDoc['emblem'];
  kind: Kind;
  minDawns: number;
  lang: string;
  official: boolean;
  count: number;
  level: number;
}
type List = Record<string, ClanLine>;

async function readList(tx: Tx): Promise<List> {
  return ((await tx.get('clanlist', 'all'))?.clans as List | undefined) ?? {};
}

function writeList(tx: Tx, list: List, id: string, d: ClanDoc): void {
  const next: List = {
    ...list,
    [id]: {
      id, name: d.name, about: d.about, emblem: d.emblem, kind: d.kind, minDawns: d.minDawns, lang: d.lang,
      official: d.official, count: Object.keys(d.members).length, level: clanLevel(d.xp),
    },
  };
  // One document holds them all: the smallest make room for new ones.
  const ids = Object.keys(next);
  if (ids.length > LIST_MAX) {
    const out = ids.filter((i) => i !== id && !next[i].official).sort((a, b) => next[a].count - next[b].count)[0];
    delete next[out];
  }
  tx.set('clanlist', 'all', { clans: next });
}

export interface ChestView {
  points: number;
  goals: number[];
  tiers: number;
  mine: number;
  /** Tiers opened (0 = the thanks for the three who brought most). */
  taken: number[];
  top: string[];
}

export interface ClanView extends Omit<ClanLine, 'count'> {
  role: Role;
  xp: number;
  next: number | null;
  members: Array<Card & { role: Role; points: number }>;
  asking: Card[];
  chest: ChestView;
  last: ChestView | null;
  help: Array<{ id: string; uid: string; name: string; item: string; need: number; got: number; gave: number; at: number }>;
}
