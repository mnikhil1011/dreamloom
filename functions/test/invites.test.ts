import { strict as assert } from 'node:assert';
import { beforeEach, describe, it } from 'node:test';
import { initializeApp, getApps } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { FirestoreStore } from '../src/firestore_store';
import {
  DAILY_CAP, ENTRY_WINDOW_MS, Invites, MAX_FRIENDS, MIN_PLAY_MS, dayKey, normaliseCode,
} from '../src/invites';
import { MemoryStore, type Store } from '../src/store';

const DAY = 24 * 3600 * 1000;
const T0 = Date.UTC(2027, 2, 10, 12);

/** Deterministic random numbers so code collisions can be forced. */
function seq(values: number[]): () => number {
  let i = 0;
  return () => values[i++ % values.length];
}

type Backend = { name: string; make: () => Promise<Store> };
const backends: Backend[] = [
  { name: 'memory', make: async () => new MemoryStore() },
];

const emulator = process.env.FIRESTORE_EMULATOR_HOST;
if (emulator) {
  const project = process.env.GCLOUD_PROJECT ?? 'demo-dreamloom';
  if (!getApps().length) initializeApp({ projectId: project });
  const db = getFirestore();
  backends.push({
    name: 'firestore emulator',
    make: async () => {
      // Wipe the emulator's data so each test starts empty.
      await fetch(
        `http://${emulator}/emulator/v1/projects/${project}/databases/(default)/documents`,
        { method: 'DELETE' },
      );
      return new FirestoreStore(db);
    },
  });
}

describe('code normalising', () => {
  it('matches the app', () => {
    assert.equal(normaliseCode(' dream-7k2q '), 'DREAM-7K2Q');
    assert.equal(normaliseCode('7k2q'), 'DREAM-7K2Q');
    assert.equal(normaliseCode('DREAM7K2Q'), 'DREAM-7K2Q');
    assert.equal(normaliseCode('??'), null);
    assert.equal(normaliseCode(42), null);
    assert.equal(normaliseCode('x'.repeat(100)), null);
  });
  it('day keys are UTC dates', () => {
    assert.equal(dayKey(T0), '2027-03-10');
  });
});

for (const backend of backends) {
  describe(`invites (${backend.name})`, () => {
    let store: Store;
    let inv: Invites;
    beforeEach(async () => {
      store = await backend.make();
      inv = new Invites(store);
    });

    /** Makes [n] friends who used [inviter]'s code at [at]. */
    async function friends(inviter: string, n: number, at = T0, prefix = 'f') {
      const code = await inv.createCode(inviter, at);
      const ids: string[] = [];
      for (let i = 0; i < n; i++) {
        const id = `${prefix}${i}`;
        await inv.createCode(id, at);
        const r = await inv.applyCode(id, code, at);
        assert.equal(r.ok, true);
        ids.push(id);
      }
      return ids;
    }

    describe('createCode', () => {
      it('gives each player one code, the same every time', async () => {
        const a = await inv.createCode('alice', T0);
        assert.match(a, /^DREAM-[2-9A-Z]{4}$/);
        assert.equal(await inv.createCode('alice', T0 + DAY), a);
        assert.notEqual(await inv.createCode('bob', T0), a);
      });

      it('codes are unique even when the random numbers collide', async () => {
        inv = new Invites(store, seq([0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.9, 0.9, 0.9, 0.9]));
        const a = await inv.createCode('alice', T0);
        const b = await inv.createCode('bob', T0);
        assert.notEqual(a, b);
      });

      it('many players never share a code', async () => {
        const codes = new Set<string>();
        for (let i = 0; i < 40; i++) codes.add(await inv.createCode(`p${i}`, T0));
        assert.equal(codes.size, 40);
      });
    });

    describe('applyCode', () => {
      it('links a friend to the inviter', async () => {
        const code = await inv.createCode('alice', T0);
        await inv.createCode('bob', T0);
        assert.deepEqual(await inv.applyCode('bob', code.toLowerCase(), T0 + 1000), {
          ok: true, inviter: 'alice',
        });
        const s = await inv.listRewards('alice', T0 + 2000);
        assert.equal(s.pending, 1);
        assert.equal(s.qualified, 0);
      });

      it('refuses the player\'s own code', async () => {
        const code = await inv.createCode('alice', T0);
        assert.deepEqual(await inv.applyCode('alice', code, T0), { ok: false, reason: 'own-code' });
      });

      it('refuses unknown and malformed codes', async () => {
        await inv.createCode('bob', T0);
        assert.deepEqual(await inv.applyCode('bob', 'DREAM-ZZZZ', T0), { ok: false, reason: 'invalid' });
        assert.deepEqual(await inv.applyCode('bob', '!!', T0), { ok: false, reason: 'invalid' });
        assert.deepEqual(await inv.applyCode('bob', undefined, T0), { ok: false, reason: 'invalid' });
      });

      it('a player can enter only one code, once', async () => {
        const a = await inv.createCode('alice', T0);
        const c = await inv.createCode('carol', T0);
        await inv.createCode('bob', T0);
        assert.equal((await inv.applyCode('bob', a, T0)).ok, true);
        assert.deepEqual(await inv.applyCode('bob', c, T0), { ok: false, reason: 'already-applied' });
      });

      it('the 7-day window holds', async () => {
        const a = await inv.createCode('alice', T0);
        await inv.createCode('bob', T0);
        await inv.createCode('dan', T0);
        assert.equal((await inv.applyCode('bob', a, T0 + ENTRY_WINDOW_MS)).ok, true);
        assert.deepEqual(await inv.applyCode('dan', a, T0 + ENTRY_WINDOW_MS + 1), {
          ok: false, reason: 'window-closed',
        });
      });

      it('the same code sent again (a lost answer, retried) is accepted', async () => {
        const a = await inv.createCode('alice', T0);
        await inv.createCode('bob', T0);
        assert.equal((await inv.applyCode('bob', a, T0)).ok, true);
        assert.deepEqual(await inv.applyCode('bob', a.toLowerCase(), T0 + 5000), {
          ok: true, inviter: 'alice',
        });
        const s = await inv.listRewards('alice', T0 + 6000);
        assert.equal(s.pending, 1, 'still one friend');
      });

      it('a friend who reached Dawn before the code arrived still qualifies', async () => {
        const a = await inv.createCode('alice', T0);
        await inv.createCode('bob', T0);
        await inv.reportFirstDawn('bob', T0 + 3600_000);
        assert.equal((await inv.applyCode('bob', a, T0 + 2 * 3600_000)).ok, true);
        assert.equal((await inv.listRewards('alice', T0 + 3 * 3600_000)).qualified, 1);
      });
    });

    describe('first Dawn and rewards', () => {
      it('a first Dawn reported moments after install waits until real play time has passed', async () => {
        // A script with fresh accounts can call createCode, applyCode and
        // reportFirstDawn back to back; a real first Dawn takes far longer.
        const [bob] = await friends('alice', 1);
        assert.deepEqual(await inv.reportFirstDawn(bob, T0 + 1000), { qualified: false });
        let s = await inv.listRewards('alice', T0 + 2000);
        assert.equal(s.qualified, 0);
        assert.equal(s.waiting, 1);
        s = await inv.listRewards('alice', T0 + MIN_PLAY_MS);
        assert.equal(s.qualified, 1, 'qualifies once the time has passed');
        assert.equal(s.waiting, 0);
      });

      it('a code applied right after a too-quick first Dawn also waits', async () => {
        const a = await inv.createCode('alice', T0);
        await inv.createCode('bob', T0);
        await inv.reportFirstDawn('bob', T0 + 1000);
        assert.equal((await inv.applyCode('bob', a, T0 + 2000)).ok, true);
        assert.equal((await inv.listRewards('alice', T0 + 3000)).qualified, 0);
        assert.equal((await inv.listRewards('alice', T0 + MIN_PLAY_MS)).qualified, 1);
      });

      it('a friend qualifies at first Dawn, reported once', async () => {
        const [bob] = await friends('alice', 1);
        assert.deepEqual(await inv.reportFirstDawn(bob, T0 + 3600_000), { qualified: true });
        assert.deepEqual(await inv.reportFirstDawn(bob, T0 + 7200_000), { qualified: true });
        const s = await inv.listRewards('alice', T0 + 7200_000);
        assert.equal(s.qualified, 1);
        assert.equal(s.pending, 0);
      });

      it('players without an inviter can report Dawn harmlessly', async () => {
        await inv.createCode('solo', T0);
        assert.deepEqual(await inv.reportFirstDawn('solo', T0), { qualified: false });
      });

      it('at most 10 friends qualify per day; the rest wait for tomorrow', async () => {
        const ids = await friends('alice', DAILY_CAP + 3);
        for (const id of ids) await inv.reportFirstDawn(id, T0 + MIN_PLAY_MS);
        let s = await inv.listRewards('alice', T0 + MIN_PLAY_MS + 1000);
        assert.equal(s.qualified, DAILY_CAP);
        assert.equal(s.waiting, 3);
        // Later the same day: still capped.
        s = await inv.listRewards('alice', T0 + 3600_000);
        assert.equal(s.qualified, DAILY_CAP);
        // Next UTC day: the waiting friends qualify.
        s = await inv.listRewards('alice', T0 + DAY);
        assert.equal(s.qualified, DAILY_CAP + 3);
        assert.equal(s.waiting, 0);
      });

      it('rewards are recorded once and never above what qualified', async () => {
        const ids = await friends('alice', 3);
        await inv.reportFirstDawn(ids[0], T0 + MIN_PLAY_MS);
        await inv.reportFirstDawn(ids[1], T0 + MIN_PLAY_MS);
        assert.deepEqual(await inv.claimReward('alice', 5), { claimed: 2 });
        assert.deepEqual(await inv.claimReward('alice', 1), { claimed: 2 }, 'never goes down');
        assert.deepEqual(await inv.claimReward('alice', 'lots'), { claimed: 2 });
        const s = await inv.listRewards('alice', T0 + MIN_PLAY_MS + 1000);
        assert.equal(s.claimed, 2);
        await inv.reportFirstDawn(ids[2], T0 + MIN_PLAY_MS + 3000);
        assert.deepEqual(await inv.claimReward('alice', 3), { claimed: 3 });
      });

      it('the reward count stops at 50 friends', async () => {
        const ids = await friends('alice', MAX_FRIENDS + 2, T0);
        for (let i = 0; i < ids.length; i++) {
          await inv.reportFirstDawn(ids[i], T0 + Math.floor(i / DAILY_CAP) * DAY);
        }
        const s = await inv.listRewards('alice', T0 + 10 * DAY);
        assert.equal(s.qualified, MAX_FRIENDS);
        assert.deepEqual(await inv.claimReward('alice', 99), { claimed: MAX_FRIENDS });
      });
    });
  });
}
