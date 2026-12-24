import { strict as assert } from 'node:assert';
import { beforeEach, describe, it } from 'node:test';
import {
  CHEST, DAY_CAP, dice, HOT, HOUR_CAP, League, MOST_AT_ONCE, PACE, SEATS, standings, toMoveUp, weekOf, weekStart, type LeagueView,
} from '../src/league';
import { DAY_MS, Social } from '../src/social';
import type { Store } from '../src/store';
import { backends } from './backends';

const HOUR = 3600_000;
// A Monday, 00:00 UTC.
const MON = Date.UTC(2027, 2, 8);

it('weeks run from Monday to Sunday, UTC', () => {
  assert.equal(weekStart(weekOf(MON)), MON);
  assert.equal(weekOf(MON - 1), weekOf(MON) - 1);
  assert.equal(weekOf(MON + 7 * DAY_MS - 1), weekOf(MON));
});

describe('standings', () => {
  const look = (uid: string) => ({ name: uid, avatar: '' });
  const at = MON + 6 * DAY_MS;
  it('twenty seats, Dreamfolk marked and always the same', () => {
    const go = () => standings('g', weekOf(MON), 1, [{ uid: 'a', points: 50, at: 1 }], 'a', at, look);
    const rows = go();
    assert.equal(rows.length, SEATS);
    assert.equal(rows.filter((r) => r.folk).length, SEATS - 1);
    assert.ok(rows.filter((r) => r.folk).every((r) => r.uid === null && r.zone === 'stay'));
    assert.deepEqual(go(), rows);
    assert.equal(new Set(rows.map((r) => r.name)).size, SEATS, 'nobody twice');
  });
  it('Dreamfolk only ever gain points, and never pass the pace by much', () => {
    for (let g = 0; g < 30; g++) {
      let before = new Map<string, number>();
      for (let h = 0; h <= 168; h += 7) {
        const rows = standings(`g${g}`, weekOf(MON), 3, [], '', MON + h * HOUR, look);
        for (const r of rows) {
          assert.ok(r.points >= (before.get(r.name) ?? 0));
          assert.ok(r.points <= PACE[3] * 1.7);
        }
        before = new Map(rows.map((r) => [r.name, r.points]));
      }
    }
  });
  it('they never keep a person from moving up', () => {
    const seats = Array.from({ length: 7 }, (_, i) => ({ uid: `p${i}`, points: toMoveUp(2) + 7 - i, at: i }));
    const up = standings('g', weekOf(MON), 2, seats, 'p0', at, look).filter((r) => r.zone === 'up');
    assert.deepEqual(up.map((r) => r.uid), ['p0', 'p1', 'p2', 'p3', 'p4']);
  });
  it('a place among the first is not enough without playing', () => {
    const rows = standings('g', weekOf(MON), 2, [{ uid: 'a', points: toMoveUp(2) - 1, at: 1 }], 'a', at, look);
    assert.notEqual(rows.find((r) => r.me)!.zone, 'up');
  });
  it('nobody falls out of Pillow', () => {
    const seats = [{ uid: 'a', points: 1, at: 1 }];
    const zone = (tier: number) => standings('g', weekOf(MON), tier, seats, 'a', MON + 7 * DAY_MS, look).find((r) => r.me)!.zone;
    assert.equal(zone(0), 'stay');
    assert.equal(zone(3), 'down');
  });
  it('level points: whoever got there first', () => {
    const rows = standings('g', weekOf(MON), 0, [{ uid: 'late', points: 9999, at: 9 }, { uid: 'soon', points: 9999, at: 2 }], '', at, look);
    assert.deepEqual(rows.slice(0, 2).map((r) => r.uid), ['soon', 'late']);
  });
  it('dice are fair', () => {
    const rolls = Array.from({ length: 2000 }, (_, i) => dice(`x${i}`));
    assert.ok(rolls.every((r) => r >= 0 && r < 1));
    assert.ok(Math.abs(rolls.reduce((a, b) => a + b, 0) / 2000 - 0.5) < 0.03);
  });
});

for (const backend of backends) {
  describe(`the league (${backend.name})`, () => {
    let store: Store;
    let s: Social;
    let l: League;
    let total: Record<string, number>;
    beforeEach(async () => {
      store = await backend.make();
      s = new Social(store);
      l = new League(store);
      total = {};
    });
    /** Does [n] missions (10 points each) and reports. */
    const play = async (u: string, n: number, now: number): Promise<LeagueView> => {
      if (total[u] === undefined) {
        await s.hello(u, {}, now);
        total[u] = 500;
        await l.score(u, { missions: 500 }, now);
      }
      total[u] += n;
      return l.score(u, { missions: total[u] }, now);
    };
    const mine = (v: LeagueView) => v.rows.find((r) => r.me);
    /** Plays [points] over the days of a week. */
    const week = async (u: string, points: number, start: number) => {
      for (let i = 0; i < points / 80; i++) await play(u, 8, start + Math.floor(i / 3) * DAY_MS + (i % 3) * HOUR);
    };

    it('the first call sets the mark; then only new deeds count', async () => {
      await s.hello('a', {}, MON);
      const first = await l.score('a', { missions: 900, dives: 70 }, MON);
      assert.deepEqual([first.points, first.rows.length], [0, 0]);
      const v = await l.score('a', { missions: 901, dives: 72 }, MON + 1);
      assert.equal(v.points, 26);
      assert.equal(v.rows.length, SEATS);
      assert.equal((await l.score('a', { missions: 901, dives: 72 }, MON + 2)).points, 26, 'the same call again');
    });

    it('an older save, nonsense and huge numbers give nothing extra', async () => {
      await play('a', 2, MON);
      for (const bad of [null, 'x', { missions: 'NaN' }, { missions: -5 }, { missions: Infinity }, []]) {
        assert.equal((await l.score('a', bad, MON + 5)).points, 20);
      }
      assert.ok(MOST_AT_ONCE * 10 > HOUR_CAP);
      assert.equal((await l.score('a', { missions: 1e12 }, MON + 6)).points, HOUR_CAP);
    });

    it('the hour and the day have limits', async () => {
      assert.equal((await play('a', 50, MON)).points, HOUR_CAP);
      assert.equal((await play('a', 50, MON + 1)).points, HOUR_CAP);
      let v = await play('a', 50, MON + HOUR);
      assert.equal(v.points, 2 * HOUR_CAP);
      for (let h = 2; h < 9; h++) v = await play('a', 50, MON + h * HOUR);
      assert.deepEqual([v.points, v.today], [DAY_CAP, DAY_CAP]);
      assert.equal((await play('a', 1, MON + DAY_MS)).points, DAY_CAP + 10);
    });

    it('a good week: a chest once, a tier up, and a frame', async () => {
      await week('a', 1200, MON);
      const next = MON + 7 * DAY_MS;
      const v = await l.score('a', { missions: total.a }, next + HOUR);
      assert.equal(v.tier, 1);
      assert.equal(v.rows.length, 0, 'the new week starts with the first point');
      await l.score('a', { missions: total.a }, next + 2 * HOUR);
      const paid = (await s.inbox('a')).filter((i) => i.kind === 'league');
      assert.equal(paid.length, 1);
      assert.deepEqual([paid[0].stars, paid[0].place, paid[0].zone], [CHEST[0] * 2, 1, 'up']);
      const me = async (now: number) => (await s.hello('a', {}, now)).me.frame;
      assert.equal(await me(next + HOUR), 1);
      assert.equal(await me(next + 7 * DAY_MS), 0, 'for a week');
      assert.equal((await play('a', 1, next + 3 * HOUR)).tier, 1);
    });

    it('weeks away cost one tier, not one each', async () => {
      await play('a', 1, MON);
      await store.run(async (tx) => tx.update('rank', 'a', { tier: 3 }));
      const later = MON + 6 * 7 * DAY_MS;
      const v = await l.score('a', { missions: total.a }, later);
      // One down for the last places, one for the time away.
      assert.ok(v.tier >= 1 && v.tier <= 2);
      for (let d = 1; d < 5; d++) {
        assert.equal((await l.score('a', { missions: total.a }, later + d * HOUR)).tier, v.tier);
      }
      assert.equal((await play('a', 1, later + 6 * HOUR)).tier, v.tier);
    });

    it('a group holds twenty people, the next one opens', async () => {
      for (let i = 0; i < SEATS + 1; i++) await play(`u${i}`, 1, MON + i);
      const v = await play('u0', 0, MON + 100);
      assert.ok(v.rows.every((r) => !r.folk));
      const alone = await play(`u${SEATS}`, 0, MON + 100);
      assert.equal(alone.rows.filter((r) => !r.folk).length, 1);
    });

    it('two at once both get a seat', async () => {
      await play('a', 0, MON);
      await play('b', 0, MON);
      await Promise.all([play('a', 1, MON + 1), play('b', 1, MON + 1)]);
      const v = await play('a', 0, MON + 2);
      assert.equal(v.rows.filter((r) => !r.folk).length, 2);
    });

    it('someone always at the limit plays apart', async () => {
      await play('fair', 1, MON);
      await play('fast', 0, MON);
      await store.run(async (tx) => tx.update('rank', 'fast', { hot: HOT }));
      const v = await play('fast', 1, MON + 1);
      assert.equal(v.rows.filter((r) => !r.folk).length, 1);
      assert.equal(mine(v)!.uid, 'fast');
    });

    it('a blocked player has no name in the list', async () => {
      await play('a', 1, MON);
      await play('b', 1, MON);
      await s.block('a', 'b', MON);
      const row = (await play('a', 0, MON + 5)).rows.find((r) => r.uid === 'b');
      assert.equal(row!.name, '');
    });
  });
}
