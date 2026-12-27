import { readClanOf } from './clans';
import { hasBadWord, hasContact } from './filter';
import { STICKERS } from './kindness';
import { DAY_MS, SETTLED_LEVEL, isUid, moreWords, readSocial } from './social';
import type { Doc, Store, Tx } from './store';

/**
 * Chat and its safety tools (1.7 plan, S8 and S9).
 *
 *   rooms/{global | clan_ID}   msgs: the last ones, oldest first
 *   safety/{uid}               rules accepted, under 16, strikes, limits
 *   reports/{key}              one per message, player or clan reported
 *
 * Rooms and reports carry expireAt: Firestore deletes them by itself then
 * (the TTL rules in firestore.indexes.json), as the privacy policy says.
 *
 * There are no private messages. Every typed line passes the filter before
 * anybody sees it.
 */
export const KEEP = { global: 100, clan: 200 };
export const KEEP_MS = { global: 7 * DAY_MS, clan: 30 * DAY_MS };
export const TEXT_MAX = 120;
/** Ready phrases; the phone holds their words in its own language. */
export const PHRASES = [
  'hello', 'thanks', 'luck', 'night', 'welcome', 'pearls', 'fruit', 'sand', 'chest', 'gifts', 'congrats', 'sorry', 'yes', 'no',
];
export const GAP_MS = { global: 10_000, clan: 3_000 };
export const SLOW_GAP_MS = 30_000;
/** Messages in five minutes from which everybody has to wait longer. */
export const BUSY = 40;
export const HOUR_MAX = 30;
export const HIDE_AT = 3;
export const REPORTS_A_DAY = 20;
export const STRIKE_DAYS = 90;
export const REPORT_KEEP_DAYS = 90;
export const WHY = ['rude', 'sexual', 'threat', 'spam', 'private', 'other'];
/** "For good", as a time. */
export const FOREVER = 8.64e15;

const HOUR = 3600_000;
const num = (v: unknown): number => (typeof v === 'number' && Number.isFinite(v) ? v : 0);
const own = (o: object, k: string): boolean => Object.prototype.hasOwnProperty.call(o, k);
type RoomKind = 'global' | 'clan';

interface Msg {
  id: string;
  uid: string;
  name: string;
  avatar: string;
  at: number;
  text?: string;
  phrase?: string;
  sticker?: string;
  /** Who reported it: it is gone for them at once. */
  by?: string[];
  hidden?: boolean;
}

export interface Safety {
  rulesAt: number;
  young: boolean;
  strikes: Array<{ at: number; what: string }>;
  mutedUntil: number;
  last: Partial<Record<RoomKind, number>>;
  lastText: string;
  hour: number;
  hourCount: number;
  reportDay: number;
  reports: number;
  /** Rooms with lines of theirs, and since when: to find them all again. */
  rooms?: Record<string, number>;
}

export async function readSafety(tx: Tx, uid: string): Promise<Safety> {
  const d = (await tx.get('safety', uid)) as Partial<Safety> | null;
  return {
    rulesAt: 0, young: false, strikes: [], mutedUntil: 0, last: {}, lastText: '', hour: 0, hourCount: 0, reportDay: 0, reports: 0,
    ...(d ?? {}),
  };
}

const writeSafety = (tx: Tx, uid: string, s: Safety): void => tx.set('safety', uid, s as unknown as Doc);

/** Strikes of the last 90 days. */
const fresh = (s: Safety, now: number): Safety['strikes'] => s.strikes.filter((x) => now - x.at < STRIKE_DAYS * DAY_MS);

/** Warning, 24 hours, 7 days, for good. */
export function strike(s: Safety, what: string, now: number): Safety {
  const strikes = [...fresh(s, now), { at: now, what }];
  const mute = [0, 0, DAY_MS, 7 * DAY_MS][strikes.length];
  const until = mute === undefined ? FOREVER : mute === 0 ? 0 : now + mute;
  return { ...s, strikes, mutedUntil: Math.max(s.mutedUntil, until) };
}

export type SendReason =
  | 'rules' | 'young' | 'muted' | 'too-soon' | 'contact' | 'words' | 'same' | 'too-long' | 'closed' | 'new' | 'empty';

export interface RoomView {
  msgs: Array<Omit<Msg, 'by' | 'hidden'> & { me: boolean }>;
  /** Rules accepted once: typing is open. */
  rules: boolean;
  young: boolean;
  mutedUntil: number;
  /** A message was taken away in the last week: say so. */
  warned: boolean;
  gap: number;
}

export class Chat {
  constructor(private readonly store: Store) {}

  private async open(tx: Tx, uid: string, kind: unknown, now: number):
    Promise<{ kind: RoomKind; id: string; safety: Safety; profile: Doc } | { reason: SendReason }> {
    const safety = await readSafety(tx, uid);
    const profile = (await tx.get('profiles', uid)) ?? {};
    if (kind === 'clan') {
      const clan = await readClanOf(tx, uid);
      return clan ? { kind, id: `clan_${clan.id}`, safety, profile } : { reason: 'closed' };
    }
    if (kind !== 'global' || safety.young) return { reason: 'closed' };
    // A throwaway account can't walk in and shout.
    const player = await tx.get('players', uid);
    const born = num(player?.installTime) || now;
    if (num(profile.dawns) < SETTLED_LEVEL || now - born < DAY_MS) return { reason: 'new' };
    // The room is for 16 and over: the age question comes before the first look.
    if (!safety.rulesAt) return { reason: 'rules' };
    return { kind, id: 'global', safety, profile };
  }

  view(uid: string, room: unknown, now: number): Promise<RoomView | { reason: SendReason }> {
    return this.store.run(async (tx) => {
      const r = await this.open(tx, uid, room, now);
      if ('reason' in r) return r;
      const msgs = await readRoom(tx, r.id, r.kind, now);
      const social = await readSocial(tx, uid, now);
      return {
        msgs: msgs
          .filter((m) => !m.hidden && !(m.by ?? []).includes(uid) && !own(social.blocked, m.uid) && !own(social.shut ?? {}, m.uid))
          .map(({ by: _by, hidden: _hidden, ...m }) => ({ ...m, me: m.uid === uid })),
        rules: r.safety.rulesAt > 0,
        young: r.safety.young,
        mutedUntil: r.safety.mutedUntil > now ? r.safety.mutedUntil : 0,
        warned: fresh(r.safety, now).some((s) => now - s.at < 7 * DAY_MS),
        gap: gapOf(msgs, r.kind, now),
      };
    });
  }

  /** The rules, read and accepted; [young] comes from the age question. */
  accept(uid: string, young: unknown, now: number): Promise<{ ok: true }> {
    return this.store.run(async (tx) => {
      const s = await readSafety(tx, uid);
      // Answering again can't undo "under 16".
      writeSafety(tx, uid, { ...s, rulesAt: s.rulesAt || now, young: s.young || young === true });
      return { ok: true as const };
    });
  }

  send(uid: string, data: Doc, now: number): Promise<{ ok: true; id: string } | { ok: false; reason: SendReason; wait?: number }> {
    return this.store.run(async (tx): Promise<{ ok: true; id: string } | { ok: false; reason: SendReason; wait?: number }> => {
      const r = await this.open(tx, uid, data.room, now);
      if ('reason' in r) return { ok: false, reason: r.reason };
      const { safety } = r;
      const typed = typeof data.text === 'string';
      const text = typed ? (data.text as string).slice(0, 1000).normalize('NFC').trim().replace(/\s+/g, ' ') : '';
      const phrase = PHRASES.find((p) => p === data.phrase);
      const sticker = STICKERS.find((p) => p === data.sticker);
      if (typed) {
        if (safety.young) return { ok: false, reason: 'young' };
        if (!safety.rulesAt) return { ok: false, reason: 'rules' };
        if (safety.mutedUntil > now) return { ok: false, reason: 'muted' };
        if (text.length === 0) return { ok: false, reason: 'empty' };
        if ([...text].length > TEXT_MAX) return { ok: false, reason: 'too-long' };
      } else if (!phrase && !sticker) {
        return { ok: false, reason: 'empty' };
      }
      const msgs = await readRoom(tx, r.id, r.kind, now);
      const wait = num(safety.last[r.kind]) + gapOf(msgs, r.kind, now) - now;
      if (wait > 0) return { ok: false, reason: 'too-soon', wait };
      const hour = Math.floor(now / HOUR);
      const count = safety.hour === hour ? safety.hourCount : 0;
      if (r.kind === 'global' && count >= HOUR_MAX) return { ok: false, reason: 'too-soon', wait: (hour + 1) * HOUR - now };
      if (typed) {
        if (hasContact(text)) return { ok: false, reason: 'contact' };
        if (hasBadWord(text, await moreWords(tx))) return { ok: false, reason: 'words' };
        if (text.toLowerCase() === safety.lastText) return { ok: false, reason: 'same' };
      }
      const id = `${now.toString(36)}-${uid.slice(0, 40)}`;
      const msg: Msg = {
        id, uid, name: String(r.profile.name ?? ''), avatar: String(r.profile.avatar ?? ''), at: now,
        ...(typed ? { text } : phrase ? { phrase } : { sticker }),
      };
      tx.set('rooms', r.id, { msgs: [...msgs, msg].slice(-KEEP[r.kind]), expireAt: new Date(now + KEEP_MS[r.kind]) });
      writeSafety(tx, uid, {
        ...safety, last: { ...safety.last, [r.kind]: now }, lastText: typed ? text.toLowerCase() : safety.lastText,
        hour, hourCount: count + (r.kind === 'global' ? 1 : 0),
        rooms: {
          ...Object.fromEntries(Object.entries(safety.rooms ?? {}).filter(([, at]) => now - at < KEEP_MS.clan)), [r.id]: now,
        },
      });
      return { ok: true, id };
    });
  }

  /**
   * Reports a message ({room, id}), a player ({uid}) or a clan ({clan}).
   * The same person counts once; a message is hidden at the third.
   */
  report(uid: string, data: Doc, now: number): Promise<{ ok: true } | { ok: false; reason: 'gone' | 'enough' }> {
    return this.store.run(async (tx): Promise<{ ok: true } | { ok: false; reason: 'gone' | 'enough' }> => {
      const me = await readSafety(tx, uid);
      const day = Math.floor(now / DAY_MS);
      const made = me.reportDay === day ? me.reports : 0;
      if (made >= REPORTS_A_DAY) return { ok: false, reason: 'enough' };
      const why = WHY.find((w) => w === data.why) ?? 'other';

      let key: string;
      let about: Doc;
      let hide: (() => void) | null = null;
      if (typeof data.id === 'string') {
        const r = await this.open(tx, uid, data.room, now);
        if ('reason' in r) return { ok: false, reason: 'gone' };
        const msgs = await readRoom(tx, r.id, r.kind, now);
        const i = msgs.findIndex((m) => m.id === data.id);
        if (i < 0 || msgs[i].uid === uid) return { ok: false, reason: 'gone' };
        const m = msgs[i];
        const by = [...new Set([...(m.by ?? []), uid])];
        key = `msg-${m.id}`;
        // The owner looked and found nothing wrong: those who reported it
        // before can hide it for themselves, but not for everybody again.
        const seen = await tx.get('reports', key);
        const judged = seen?.state === 'done' ? ((seen.by as object | undefined) ?? {}) : {};
        msgs[i] = { ...m, by, hidden: m.hidden || by.filter((u) => !own(judged, u)).length >= HIDE_AT };
        hide = () => tx.update('rooms', r.id, { msgs });
        about = {
          what: 'message', uid: m.uid, name: m.name, room: r.id, msg: m.id, text: m.text ?? m.phrase ?? m.sticker ?? '',
          around: msgs.slice(Math.max(0, i - 4), i + 3).map((x) => ({ name: x.name, text: x.text ?? x.phrase ?? x.sticker ?? '' })),
        };
      } else if (typeof data.clan === 'string' && /^[a-z0-9_]{4,40}$/.test(data.clan)) {
        const clan = await tx.get('clans', data.clan);
        if (!clan) return { ok: false, reason: 'gone' };
        key = `clan-${data.clan}`;
        about = { what: 'clan', clan: data.clan, name: clan.name, text: clan.about };
      } else {
        const p = isUid(data.uid) && data.uid !== uid ? await tx.get('profiles', data.uid) : null;
        if (!p) return { ok: false, reason: 'gone' };
        key = `player-${data.uid}`;
        about = { what: 'player', uid: data.uid, name: p.name, text: '' };
      }
      const old = await tx.get('reports', key);
      const by = { ...((old?.by as Record<string, string> | undefined) ?? {}), [uid]: why };
      // Closed and reported again by someone new: back in the queue.
      const again = old?.state !== 'done' || !own((old.by as object) ?? {}, uid);
      hide?.();
      tx.set('reports', key, { ...(old ?? {}), ...about, by, at: old?.state === 'open' ? old.at : now, state: again ? 'open' : 'done',
        expireAt: new Date(now + REPORT_KEEP_DAYS * DAY_MS),
      });
      writeSafety(tx, uid, { ...me, reportDay: day, reports: made + 1 });
      return { ok: true };
    });
  }
}

export async function readRoom(tx: Tx, id: string, kind: RoomKind, now: number): Promise<Msg[]> {
  const msgs = ((await tx.get('rooms', id))?.msgs as Msg[] | undefined) ?? [];
  return msgs.filter((m) => now - m.at < KEEP_MS[kind]);
}

function gapOf(msgs: Msg[], kind: RoomKind, now: number): number {
  if (kind === 'clan') return GAP_MS.clan;
  return msgs.filter((m) => now - m.at < 5 * 60_000).length >= BUSY ? SLOW_GAP_MS : GAP_MS.global;
}
