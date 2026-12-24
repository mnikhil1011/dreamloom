import { readClanOf } from './clans';
import { normaliseCode } from './invites';
import { DAY_MS, readSocial } from './social';
import type { Doc, Store, Tx } from './store';

/**
 * Notifications about friends and the clan (1.7, S10), only for players who switched
 * them on. At most one a day, never between 22:00 and 08:00 their time,
 * never while they play. The game's own reminders make room for it, so a
 * phone never shows more than two a day in all.
 *
 *   push/{uid}  fid (the phone's Firebase installation ID), offset (minutes), day (their day of the last one)
 */
export const QUIET_FROM = 22;
export const QUIET_TO = 8;
export const PLAYING_MS = 10 * 60 * 1000;

/** Islands reached before a player can have some to give. */
const HELP_ISLAND: Record<string, number> = { pearl: 1, fruit: 2, sand: 3 };
const HELP_NAMES: Record<string, string> = { pearl: 'pearls', fruit: 'starfruit', sand: 'sleep sand' };

export interface Note {
  uid: string;
  fid: string;
  title: string;
  body: string;
}

export class Push {
  constructor(private readonly store: Store) {}

  /** The phone's address for notifications; anything but text switches off. */
  set(uid: string, data: Doc): Promise<{ ok: true; on: boolean }> {
    return this.store.run(async (tx) => {
      const fid = data.fid;
      if (typeof fid !== 'string' || !/^[\w-]{20,200}$/.test(fid)) {
        tx.delete('push', uid);
        return { ok: true, on: false };
      }
      const old = await tx.get('push', uid);
      const raw = typeof data.offset === 'number' && Number.isFinite(data.offset) ? Math.round(data.offset) : 0;
      const doc: Doc = { fid, offset: Math.max(-720, Math.min(840, raw)) };
      if (typeof old?.day === 'number') doc.day = old.day;
      tx.set('push', uid, doc);
      return { ok: true, on: true };
    });
  }

  /** The phone's address stopped working: forget it, unless it changed. */
  gone(uid: string, fid: string): Promise<void> {
    return this.store.run(async (tx) => {
      if ((await tx.get('push', uid))?.fid === fid) tx.delete('push', uid);
    });
  }

  /**
   * What other players should hear about [action], which just gave
   * [result]. Everyone in the answer has used their one place for the day.
   */
  async notes(uid: string, action: unknown, data: Doc, result: unknown, now: number): Promise<Note[]> {
    const r = result as { ok?: unknown; friends?: unknown; chestTier?: unknown } | null;
    if (!r) return [];
    if (action === 'score') return typeof r.chestTier === 'number' ? this.clan(uid, 'chest', '', r.chestTier, now) : [];
    if (r.ok !== true) return [];
    if (action === 'askHelp') return typeof data.item === 'string' ? this.clan(uid, 'help', data.item, 0, now) : [];
    const about = action === 'sendGift' ? 'gift'
      : action === 'addByCode' || action === 'addPlayer' ? (r.friends === true ? 'friends' : 'ask')
        : action === 'answer' && r.friends === true ? 'friends' : null;
    if (!about) return [];
    const note = await this.store.run(async (tx) => {
      let other = data.uid;
      if (action === 'addByCode') {
        const code = normaliseCode(data.code);
        other = code ? (await tx.get('codes', code))?.owner : null;
      }
      if (typeof other !== 'string') return null;
      const at = await this.free(tx, other, now);
      if (!at) return null;
      // Whoever blocked the sender has nothing from them, and hears nothing.
      const theirs = await readSocial(tx, other, now);
      if (!(uid in (about === 'ask' ? theirs.in : theirs.friends))) return null;
      const name = (await tx.get('profiles', uid))?.name;
      if (typeof name !== 'string') return null;
      tx.update('push', other, { day: at.day });
      const [title, body] = about === 'gift' ? [`A gift from ${name}`, 'Dream dust is waiting in your town.']
        : about === 'ask' ? [`${name} wants to be friends`, 'Say yes, and visit each other’s towns.']
          : [`You and ${name} are friends`, 'Send the first gift, it costs nothing.'];
      return { uid: other, fid: at.fid, title, body };
    });
    return note ? [note] : [];
  }

  /** The phone of [uid], if it may ring now: once a day, not at night, not while they play. */
  private async free(tx: Tx, uid: string, now: number): Promise<{ fid: string; day: number } | null> {
    const p = await tx.get('push', uid);
    if (typeof p?.fid !== 'string') return null;
    const local = now + (p.offset as number) * 60_000;
    const hour = Math.floor((local % DAY_MS) / 3_600_000);
    const day = Math.floor(local / DAY_MS);
    if (hour >= QUIET_FROM || hour < QUIET_TO || p.day === day) return null;
    const last = (await tx.get('activity', uid))?.last;
    if (typeof last === 'number' && now - last < PLAYING_MS) return null;
    return { fid: p.fid, day };
  }

  /** Clanmates: somebody needs what they may have, or the chest they fill reached a tier. */
  private async clan(uid: string, about: 'help' | 'chest', item: string, tier: number, now: number): Promise<Note[]> {
    const from = await this.store.run(async (tx) => {
      const c = await readClanOf(tx, uid);
      const name = (await tx.get('profiles', uid))?.name;
      return c && typeof name === 'string' ? { id: c.id, clan: c.doc.name, name, all: Object.keys(c.doc.members) } : null;
    });
    if (!from) return [];
    // One transaction each, so thirty people don't wait for one another.
    const notes = await Promise.all(from.all.filter((m) => m !== uid).map((other) => this.store.run(async (tx): Promise<Note | null> => {
      const at = await this.free(tx, other, now);
      if (!at) return null;
      const c = await readClanOf(tx, other);
      if (c?.id !== from.id) return null;
      if (about === 'chest') {
        // Only who put something in can open it.
        if (!((c.doc.chest.by[other] ?? 0) > 0) || (c.doc.chest.taken[other] ?? []).includes(tier)) return null;
      } else {
        const profile = await tx.get('profiles', other);
        if (Number(profile?.islands ?? 0) < (HELP_ISLAND[item] ?? Infinity)) return null;
        if (uid in (await readSocial(tx, other, now)).blocked) return null;
      }
      tx.update('push', other, { day: at.day });
      return about === 'chest'
        ? { uid: other, fid: at.fid, title: `${from.clan}: the chest reached tier ${tier}`, body: 'Your stars are waiting inside.' }
        : { uid: other, fid: at.fid, title: `${from.name} needs ${HELP_NAMES[item]}`, body: 'Give one, and earn a Kindness token.' };
    })));
    return notes.filter((n) => n !== null);
  }
}
