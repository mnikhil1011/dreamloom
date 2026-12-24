import { normaliseCode } from './invites';
import { DAY_MS, readSocial } from './social';
import type { Doc, Store } from './store';

/**
 * Notifications about friends (1.7, S10), only for players who switched
 * them on. At most one a day, never between 22:00 and 08:00 their time,
 * never while they play. The game's own reminders make room for it, so a
 * phone never shows more than two a day in all.
 *
 *   push/{uid}  fid (the phone's Firebase installation ID), offset (minutes), day (their day of the last one)
 */
export const QUIET_FROM = 22;
export const QUIET_TO = 8;
export const PLAYING_MS = 10 * 60 * 1000;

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
   * What the other player should hear about [action], which just gave
   * [result]; null for nothing. Claims their one place for the day.
   */
  note(uid: string, action: unknown, data: Doc, result: unknown, now: number): Promise<Note | null> {
    const r = result as { ok?: unknown; friends?: unknown } | null;
    const about = !r || r.ok !== true ? null
      : action === 'sendGift' ? 'gift'
        : action === 'addByCode' || action === 'addPlayer' ? (r.friends === true ? 'friends' : 'ask')
          : action === 'answer' && r.friends === true ? 'friends' : null;
    if (!about) return Promise.resolve(null);
    return this.store.run(async (tx) => {
      let other = data.uid;
      if (action === 'addByCode') {
        const code = normaliseCode(data.code);
        other = code ? (await tx.get('codes', code))?.owner : null;
      }
      if (typeof other !== 'string') return null;
      const p = await tx.get('push', other);
      if (typeof p?.fid !== 'string') return null;
      // Whoever blocked the sender has nothing from them, and hears nothing.
      const theirs = await readSocial(tx, other, now);
      if (!(uid in (about === 'ask' ? theirs.in : theirs.friends))) return null;
      const last = (await tx.get('activity', other))?.last;
      if (typeof last === 'number' && now - last < PLAYING_MS) return null;
      const local = now + (p.offset as number) * 60_000;
      const hour = Math.floor((local % DAY_MS) / 3_600_000);
      const day = Math.floor(local / DAY_MS);
      if (hour >= QUIET_FROM || hour < QUIET_TO || p.day === day) return null;
      const name = (await tx.get('profiles', uid))?.name;
      if (typeof name !== 'string') return null;
      tx.update('push', other, { day });
      const [title, body] = about === 'gift' ? [`A gift from ${name}`, 'Dream dust is waiting in your town.']
        : about === 'ask' ? [`${name} wants to be friends`, 'Say yes, and visit each other’s towns.']
          : [`You and ${name} are friends`, 'Send the first gift, it costs nothing.'];
      return { uid: other, fid: p.fid, title, body };
    });
  }
}
