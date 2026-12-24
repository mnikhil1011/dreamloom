import { FOREVER, readSafety, strike, type Safety } from './chat';
import { Clans, readClanOf } from './clans';
import { dreamName } from './filter';
import type { Random } from './invites';
import { isUid, readSocial, writeSocial } from './social';
import type { Doc, Store } from './store';

/** What the review page (docs/review.html) can do, for the owner only. */
export class Review {
  constructor(private readonly store: Store, private readonly random: Random = Math.random) {}

  /** Addresses in config/admins { emails: [...] }, set by hand. */
  isAdmin(email: unknown): Promise<boolean> {
    return this.store.run(async (tx) => {
      const list = (await tx.get('config', 'admins'))?.emails;
      return typeof email === 'string' && Array.isArray(list)
        && list.some((e) => typeof e === 'string' && e.toLowerCase() === email.toLowerCase());
    });
  }

  /** Open reports, most reported first, then the oldest. */
  queue(now: number): Promise<Doc[]> {
    return this.store.run(async (tx) => {
      const open = await tx.where('reports', 'state', 'open');
      const reports = open
        .map(({ id, data }): Doc & { id: string; count: number } => ({ ...data, id, count: Object.keys(data.by as object).length }))
        .sort((a, b) => b.count - a.count || (a.at as number) - (b.at as number))
        .slice(0, 50);
      const out: Doc[] = [];
      for (const r of reports) {
        const s = isUid(r.uid) ? await readSafety(tx, r.uid) : null;
        const why = Object.values(r.by as Record<string, string>);
        // Who reported stays on the server.
        const { by: _by, expireAt: _expireAt, ...rest } = r;
        out.push({
          ...rest, why: [...new Set(why)], strikes: s?.strikes ?? [], muted: s ? Math.max(0, s.mutedUntil - now) > 0 : false,
        });
      }
      return out;
    });
  }

  /**
   * dismiss: nothing wrong, the message comes back.
   * remove: it goes, and the player takes the next step of the ladder.
   * ban: it goes, and typing is over for good.
   * A reported name or clan text is replaced with "remove" and "ban".
   */
  act(id: unknown, what: unknown, now: number): Promise<{ ok: boolean }> {
    return this.store.run(async (tx) => {
      if (typeof id !== 'string' || !/^[A-Za-z0-9_-]{1,140}$/.test(id)) return { ok: false };
      if (what !== 'dismiss' && what !== 'remove' && what !== 'ban') return { ok: false };
      const r = await tx.get('reports', id);
      if (!r) return { ok: false };
      // A second press, or a second open page: one report, one strike.
      if (r.state === 'done') return { ok: true };
      const room = typeof r.room === 'string' ? await tx.get('rooms', r.room) : null;
      const clan = typeof r.clan === 'string' ? await tx.get('clans', r.clan) : null;
      const list = clan ? await tx.get('clanlist', 'all') : null;
      // Whoever deleted their account since then stays deleted.
      const profile = isUid(r.uid) ? await tx.get('profiles', r.uid) : null;
      const uid = isUid(r.uid) && profile ? r.uid : null;
      const safety = uid ? await readSafety(tx, uid) : null;
      // A bad name also stands over the lines that were said with it.
      const rename = uid && r.what === 'player' && what !== 'dismiss' ? dreamName(this.random) : null;
      const said = rename === null ? [] : await Promise.all(['global', ...(typeof profile?.clan === 'string' ? [`clan_${profile.clan}`] : [])]
        .map(async (room) => ({ room, msgs: ((await tx.get('rooms', room))?.msgs as Doc[] | undefined) ?? [] })));

      if (room) {
        const msgs = room.msgs as Array<Doc & { id: string }>;
        tx.update('rooms', r.room as string, {
          msgs: what === 'dismiss'
            ? msgs.map((m) => (m.id === r.msg ? { ...m, hidden: false, by: [] } : m))
            : msgs.filter((m) => m.id !== r.msg),
        });
      }
      if (what !== 'dismiss') {
        if (uid && safety) {
          const next: Safety = strike(safety, String(r.what), now);
          tx.set('safety', uid, { ...next, ...(what === 'ban' ? { mutedUntil: FOREVER } : {}) } as unknown as Doc);
          if (rename !== null) {
            tx.update('profiles', uid, { name: rename });
            for (const { room: id, msgs } of said) {
              if (msgs.some((m) => m.uid === uid)) tx.update('rooms', id, { msgs: msgs.map((m) => (m.uid === uid ? { ...m, name: rename } : m)) });
            }
          }
        }
        if (clan) {
          const name = `Clan ${1000 + Math.floor(this.random() * 9000)}`;
          tx.set('clans', r.clan as string, { ...clan, name, about: '' });
          const clans = { ...((list?.clans as Record<string, Doc> | undefined) ?? {}) };
          const line = clans[r.clan as string];
          if (line) tx.set('clanlist', 'all', { clans: { ...clans, [r.clan as string]: { ...line, name, about: '' } } });
        }
      }
      tx.update('reports', id, { state: 'done', done: what, doneAt: now });
      return { ok: true };
    });
  }
}

/**
 * Everything the server knows about a player goes: asked for in the game's
 * Settings, or by mail. Reports about them stay until they are reviewed,
 * as the privacy policy says.
 */
export async function deletePlayer(store: Store, uid: string, now: number): Promise<{ ok: true }> {
  const clan = await store.run((tx) => readClanOf(tx, uid));
  await new Clans(store).leave(uid, now);
  return store.run(async (tx) => {
    const mine = await readSocial(tx, uid, now);
    const others = [...new Set([mine.friends, mine.in, mine.out, mine.blocked, mine.shut ?? {}].flatMap((m) => Object.keys(m)))];
    const theirs = await Promise.all(others.map(async (o) => ({ o, d: await readSocial(tx, o, now) })));
    const player = await tx.get('players', uid);
    const group = (await tx.get('rank', uid))?.group;
    const league = typeof group === 'string' ? await tx.get('leagues', group) : null;
    // Also the rooms of clans they left before.
    const wrote = Object.keys((await readSafety(tx, uid)).rooms ?? {});
    const rooms = await Promise.all([...new Set(['global', ...(clan ? [`clan_${clan.id}`] : []), ...wrote])]
      .map(async (id) => ({ id, d: await tx.get('rooms', id) })));
    // Towns they may have been to: friends, clanmates and the league group.
    const mates = [...Object.keys(clan?.doc.members ?? {}), ...((league?.seats as Doc[] | undefined) ?? []).map((s) => s.uid as string)];
    const towns = await Promise.all([...new Set([...others, ...mates])].filter((o) => o !== uid).map(async (o) => ({ o, d: await tx.get('towns', o) })));
    // Friends they brought keep their own rewards; only the link goes.
    const brought = await tx.where('referrals', 'inviter', uid);

    for (const { o, d } of theirs) {
      for (const m of [d.friends, d.in, d.out, d.blocked, d.shut ?? {}]) delete (m as Record<string, unknown>)[uid];
      writeSocial(tx, o, d);
    }
    if (league) tx.set('leagues', group as string, { ...league, seats: (league.seats as Doc[]).filter((s) => s.uid !== uid) });
    for (const { id, d } of rooms) if (d) tx.update('rooms', id, { msgs: (d.msgs as Doc[]).filter((m) => m.uid !== uid) });
    for (const { o, d } of towns) {
      if (!Array.isArray(d?.visitors)) continue;
      const { [uid]: _day, ...sparkDay } = (d.sparkDay as Record<string, number> | undefined) ?? {};
      tx.set('towns', o, { ...d, sparkDay, visitors: (d.visitors as Doc[]).filter((v) => v.uid !== uid) });
    }
    for (const b of brought) {
      tx.delete('referrals', b.id);
      // They were invited once and can't be again.
      tx.update('players', b.id, { invitedBy: 'gone' });
    }
    if (typeof player?.code === 'string') tx.delete('codes', player.code);
    for (const c of ['players', 'profiles', 'social', 'inbox', 'towns', 'rank', 'referrals', 'activity', 'safety', 'push']) tx.delete(c, uid);
    return { ok: true as const };
  });
}
