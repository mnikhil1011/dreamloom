import type { Store, Tx, Doc } from './store';

/**
 * Invite-a-friend rules (see "Invite a friend" in SPEC.md):
 *  - one code per player; a player enters one code, once, within 7 days of
 *    install; never their own;
 *  - a friend qualifies at their first Dawn; at most 10 friends qualify
 *    for one inviter per (UTC) day, the rest wait for the next day;
 *  - the server records which rewards were granted, so they are paid once.
 *
 * Data:
 *   players/{uid}       code, installTime, invitedBy, firstDawn, claimed
 *   codes/{code}        owner
 *   referrals/{friend}  inviter, status (pending|waiting|qualified), time,
 *                       qualifiedAt, qualifiedDay, notBefore (waiting
 *                       for MIN_PLAY_MS)
 */
export const ENTRY_WINDOW_MS = 7 * 24 * 3600 * 1000;
export const DAILY_CAP = 10;
export const MAX_FRIENDS = 50;
/**
 * A friend qualifies no sooner than this after their first call to the
 * server (about install). A real first Dawn takes over an hour of play;
 * without this, a script with fresh anonymous accounts could create,
 * apply and report Dawn back to back. Earlier reports wait, and are
 * promoted by the inviter's next listRewards.
 */
export const MIN_PLAY_MS = 20 * 60 * 1000;
export const CODE_ALPHABET = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
export const CODE_LENGTH = 4;
const MAX_CODE_TRIES = 12;

export type ApplyReason = 'invalid' | 'own-code' | 'already-applied' | 'window-closed';
export type ApplyResult = { ok: true; inviter: string } | { ok: false; reason: ApplyReason };

export interface RewardStatus {
  code: string | null;
  qualified: number;
  waiting: number;
  pending: number;
  claimed: number;
}

export type Random = () => number;

/** Same normalising as the app: upper case, no spaces, DREAM- prefix. */
export function normaliseCode(input: unknown): string | null {
  if (typeof input !== 'string' || input.length > 32) return null;
  let code = input.trim().toUpperCase().replace(/\s+/g, '');
  if (!code.startsWith('DREAM-')) {
    code = code.startsWith('DREAM') ? `DREAM-${code.slice(5)}` : `DREAM-${code}`;
  }
  return /^DREAM-[A-Z0-9]{4,8}$/.test(code) ? code : null;
}

export function dayKey(ms: number): string {
  return new Date(ms).toISOString().slice(0, 10);
}

function randomCode(random: Random, length: number): string {
  let s = '';
  for (let i = 0; i < length; i++) {
    s += CODE_ALPHABET[Math.floor(random() * CODE_ALPHABET.length)];
  }
  return `DREAM-${s}`;
}

export class Invites {
  constructor(
    private readonly store: Store,
    private readonly random: Random = Math.random,
  ) {}

  /** Returns the player's code, creating it (unique) the first time. */
  createCode(uid: string, now: number): Promise<string> {
    return this.store.run(async (tx) => {
      const player = await tx.get('players', uid);
      if (typeof player?.code === 'string') return player.code;
      for (let i = 0; i < MAX_CODE_TRIES; i++) {
        // Longer codes if the short space gets crowded.
        const code = randomCode(this.random, CODE_LENGTH + Math.floor(i / 4));
        if (await tx.get('codes', code)) continue;
        tx.set('codes', code, { owner: uid, created: now });
        tx.update('players', uid, {
          code,
          installTime: (player?.installTime as number | undefined) ?? now,
        });
        return code;
      }
      throw new Error('could not find a free code');
    });
  }

  applyCode(uid: string, rawCode: unknown, now: number): Promise<ApplyResult> {
    const code = normaliseCode(rawCode);
    return this.store.run(async (tx): Promise<ApplyResult> => {
      const player = await tx.get('players', uid);
      const referral = await tx.get('referrals', uid);
      const codeDoc = code ? await tx.get('codes', code) : null;
      const installTime = (player?.installTime as number | undefined) ?? now;
      const linkedTo = (referral?.inviter ?? player?.invitedBy) as string | undefined;
      if (linkedTo) {
        // The same code again is a retry whose answer was lost (a timeout
        // after the commit): answer as before, so the app keeps the code.
        if (codeDoc && codeDoc.owner === linkedTo) return { ok: true, inviter: linkedTo };
        return { ok: false, reason: 'already-applied' };
      }
      if (now - installTime > ENTRY_WINDOW_MS) return { ok: false, reason: 'window-closed' };
      if (!code || !codeDoc) return { ok: false, reason: 'invalid' };
      const inviter = codeDoc.owner as string;
      if (inviter === uid) return { ok: false, reason: 'own-code' };

      // A friend who already reached Dawn before the code arrived (e.g.
      // the code was queued offline) still qualifies.
      const reached = typeof player?.firstDawn === 'number';
      let status = reached ? 'waiting' : 'pending';
      const extra: Doc = {};
      const notBefore = installTime + MIN_PLAY_MS;
      if (reached && now < notBefore) {
        extra.notBefore = notBefore;
      } else if (reached && (await this.qualifiedToday(tx, inviter, now)) < DAILY_CAP) {
        status = 'qualified';
        extra.qualifiedAt = now;
        extra.qualifiedDay = dayKey(now);
      }
      tx.update('players', uid, { invitedBy: inviter, installTime });
      tx.set('referrals', uid, { inviter, status, time: now, ...extra });
      return { ok: true, inviter };
    });
  }

  /** Marks the player's first Dawn; qualifies their referral if any. */
  reportFirstDawn(uid: string, now: number): Promise<{ qualified: boolean }> {
    return this.store.run(async (tx) => {
      const player = await tx.get('players', uid);
      const referral = await tx.get('referrals', uid);
      if (typeof player?.firstDawn === 'number') {
        return { qualified: referral?.status === 'qualified' };
      }
      let qualified = false;
      let status: string | null = null;
      const installTime = (player?.installTime as number | undefined) ?? now;
      const notBefore = installTime + MIN_PLAY_MS;
      if (referral && referral.status === 'pending') {
        const inviter = referral.inviter as string;
        qualified =
          now >= notBefore && (await this.qualifiedToday(tx, inviter, now)) < DAILY_CAP;
        status = qualified ? 'qualified' : 'waiting';
      }
      tx.update('players', uid, { firstDawn: now, installTime });
      if (status) {
        tx.update('referrals', uid, qualified
          ? { status, qualifiedAt: now, qualifiedDay: dayKey(now) }
          : now < notBefore ? { status, notBefore } : { status });
      }
      return { qualified };
    });
  }

  /**
   * The inviter's progress. Friends waiting on the daily cap are promoted
   * here, oldest first, as far as today's room allows.
   */
  listRewards(uid: string, now: number): Promise<RewardStatus> {
    return this.store.run(async (tx) => {
      const player = await tx.get('players', uid);
      const refs = await tx.where('referrals', 'inviter', uid);
      const today = dayKey(now);
      let todayCount = refs.filter(
        (r) => r.data.status === 'qualified' && r.data.qualifiedDay === today,
      ).length;
      let qualified = refs.filter((r) => r.data.status === 'qualified').length;
      const waiting = refs
        .filter((r) => r.data.status === 'waiting')
        .sort((a, b) => (a.data.time as number) - (b.data.time as number));
      let stillWaiting = 0;
      for (const r of waiting) {
        const notBefore = typeof r.data.notBefore === 'number' ? r.data.notBefore : 0;
        if (todayCount < DAILY_CAP && now >= notBefore) {
          tx.update('referrals', r.id, { status: 'qualified', qualifiedAt: now, qualifiedDay: today });
          todayCount++;
          qualified++;
        } else {
          stillWaiting++;
        }
      }
      return {
        code: (player?.code as string | undefined) ?? null,
        qualified: Math.min(qualified, MAX_FRIENDS),
        waiting: stillWaiting,
        pending: refs.filter((r) => r.data.status === 'pending').length,
        claimed: (player?.claimed as number | undefined) ?? 0,
      };
    });
  }

  /**
   * Records that the app granted rewards for the first [upTo] friends.
   * Never above what qualified and never goes down, so each reward is
   * recorded once.
   */
  claimReward(uid: string, upTo: unknown): Promise<{ claimed: number }> {
    const wanted = typeof upTo === 'number' && Number.isFinite(upTo) ? Math.floor(upTo) : 0;
    return this.store.run(async (tx) => {
      const player = await tx.get('players', uid);
      const refs = await tx.where('referrals', 'inviter', uid);
      const qualified = Math.min(
        refs.filter((r) => r.data.status === 'qualified').length,
        MAX_FRIENDS,
      );
      const before = (player?.claimed as number | undefined) ?? 0;
      const claimed = Math.max(before, Math.min(wanted, qualified));
      if (claimed !== before) tx.update('players', uid, { claimed });
      return { claimed };
    });
  }

  private async qualifiedToday(tx: Tx, inviter: string, now: number): Promise<number> {
    const today = dayKey(now);
    const refs = await tx.where('referrals', 'inviter', inviter);
    return refs.filter((r) => r.data.status === 'qualified' && r.data.qualifiedDay === today).length;
  }
}
