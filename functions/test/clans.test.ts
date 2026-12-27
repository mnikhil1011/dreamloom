import { strict as assert } from 'node:assert';
import { beforeEach, describe, it } from 'node:test';
import {
  AWAY_DAYS, CHEST_GOALS, CHEST_STARS, Clans, clanLevel, HELP, HELP_EVERY_MS, HELP_KEEP_MS, MAX_COLEADERS, MAX_MEMBERS, TOP_STARS,
  type ClanDoc,
} from '../src/clans';
import { League } from '../src/league';
import { DAY_MS, Social } from '../src/social';
import type { Store } from '../src/store';
import { backends } from './backends';

const HOUR = 3600_000;
const MON = Date.UTC(2027, 2, 8);

it('clan levels', () => {
  assert.deepEqual([0, 2, 3, 9, 20, 40, 999].map(clanLevel), [1, 1, 2, 3, 4, 5, 5]);
});

for (const backend of backends) {
  describe(`clans (${backend.name})`, () => {
    let store: Store;
    let s: Social;
    let l: League;
    let c: Clans;
    const done: Record<string, number> = {};
    beforeEach(async () => {
      store = await backend.make();
      s = new Social(store);
      l = new League(store);
      c = new Clans(store);
      for (const u of ['ann', 'ben', 'cat', 'dan']) await meet(u, 10);
    });
    const meet = async (u: string, dawns = 0, now = MON) => {
      await s.hello(u, { dawns }, now);
      done[u] = 0;
      await l.score(u, { missions: 0 }, now);
    };
    const play = async (u: string, points: number, now: number) => {
      done[u] += points / 10;
      await l.score(u, { missions: done[u] }, now);
    };
    const make = async (u = 'ann', data = {}) => {
      const r = await c.create(u, { name: 'Moon Owls', ...data }, MON);
      assert.ok(r.ok, JSON.stringify(r));
      return r.id;
    };
    const doc = (id: string) => store.run(async (tx) => (await tx.get('clans', id)) as unknown as ClanDoc | null);
    const roles = async (id: string) => Object.fromEntries(Object.entries((await doc(id))!.members).map(([u, m]) => [u, m.role]));

    it('making one: a clean new name, after the first Dawn, one each', async () => {
      await meet('new', 7);
      assert.deepEqual(await c.create('new', { name: 'Star Cats' }, MON), { ok: false, reason: 'dawn' });
      const id = await make('ann', { about: '  Cosy   people ', emblem: { shape: 99, color: -1 }, kind: 'what', lang: '??' });
      const v = (await c.view('ann', MON))!;
      assert.deepEqual([v.id, v.name, v.about, v.role, v.kind, v.lang, v.level], [id, 'Moon Owls', 'Cosy people', 'leader', 'open', 'en', 1]);
      assert.deepEqual(v.emblem, { shape: 7, color: 0, back: 0 });
      assert.deepEqual(await c.create('ann', { name: 'Second' }, MON), { ok: false, reason: 'in-clan' });
      assert.deepEqual(await c.create('ben', { name: 'moon owls' }, MON), { ok: false, reason: 'taken' });
      assert.equal((await c.create('ben', { name: 'fuck' }, MON)).ok, false);
      assert.deepEqual(await c.create('ben', { name: 'Fine Name', about: 'mail me at a@b.com' }, MON), { ok: false, reason: 'about' });
      assert.deepEqual(await c.create('ben', { name: 'Fine Name', about: 'x'.repeat(81) }, MON), { ok: false, reason: 'about' });
    });

    it('joining: open, by asking, closed, too few Dawns, full', async () => {
      const id = await make();
      assert.deepEqual(await c.join('ben', id, MON), { ok: true, joined: true });
      assert.deepEqual(await c.join('ben', id, MON), { ok: true, joined: true });
      await c.edit('ann', { kind: 'ask' });
      assert.deepEqual(await c.join('cat', id, MON), { ok: true, joined: false });
      assert.deepEqual(await c.join('cat', id, MON), { ok: false, reason: 'asked' });
      assert.deepEqual(await c.answer('ben', 'cat', true, MON), { ok: false, reason: 'no' });
      assert.deepEqual((await c.view('ben', MON))!.asking, []);
      assert.equal((await c.view('ann', MON))!.asking.length, 1);
      assert.deepEqual(await c.answer('ann', 'cat', true, MON), { ok: true });
      assert.deepEqual(await c.answer('ann', 'cat', true, MON), { ok: false, reason: 'gone' });
      assert.equal((await c.view('cat', MON))!.members.length, 3);
      await c.edit('ann', { kind: 'closed' });
      assert.deepEqual(await c.join('dan', id, MON), { ok: false, reason: 'closed' });
      await c.edit('ann', { kind: 'open', minDawns: 15 });
      assert.deepEqual(await c.join('dan', id, MON), { ok: false, reason: 'dawns' });
      await c.edit('ann', { kind: 'open' });
      await store.run(async (tx) => {
        const d = (await tx.get('clans', id)) as unknown as ClanDoc;
        for (let i = 3; i < MAX_MEMBERS; i++) d.members[`x${i}`] = { role: 'member', joined: 0, seen: MON };
        tx.set('clans', id, d as never);
      });
      assert.deepEqual(await c.join('dan', id, MON), { ok: false, reason: 'full' });
      for (const bad of [null, '', '../x', 'nothere', 7]) {
        assert.deepEqual(await c.join('dan', bad, MON), { ok: false, reason: 'gone' });
      }
    });

    it('someone who found another clan meanwhile is not pulled in', async () => {
      const id = await make('ann', { kind: 'ask' });
      await c.join('ben', id, MON);
      const other = await c.create('ben', { name: 'Star Cats' }, MON);
      assert.ok(other.ok);
      assert.deepEqual(await c.answer('ann', 'ben', true, MON), { ok: false, reason: 'gone' });
      assert.equal((await c.view('ben', MON))!.name, 'Star Cats');
      assert.equal(Object.keys((await doc(id))!.asking).length, 0);
    });

    it('two taking the last seat: one gets it', async () => {
      const id = await make();
      await store.run(async (tx) => {
        const d = (await tx.get('clans', id)) as unknown as ClanDoc;
        for (let i = 2; i < MAX_MEMBERS; i++) d.members[`x${i}`] = { role: 'member', joined: 0, seen: MON };
        tx.set('clans', id, d as never);
      });
      const r = await Promise.all([c.join('ben', id, MON), c.join('cat', id, MON)]);
      assert.equal(r.filter((x) => x.ok).length, 1);
      assert.equal(Object.keys((await doc(id))!.members).length, MAX_MEMBERS);
    });

    it('finding: words, or what suits me first', async () => {
      await make('ann', { lang: 'de' });
      await c.create('ben', { name: 'Star Cats', lang: 'en' }, MON);
      await c.create('cat', { name: 'Hidden Ones', kind: 'closed' }, MON);
      assert.deepEqual((await c.find('dan', { lang: 'de' })).map((x) => x.name), ['Moon Owls', 'Star Cats']);
      assert.deepEqual((await c.find('dan', { words: ' HIDDEN' })).map((x) => x.name), ['Hidden Ones']);
      assert.deepEqual(await c.find('dan', { words: 'zebra' }), []);
    });

    it('quick join: a clan with people, else a lodge of Luma', async () => {
      assert.deepEqual(await c.quickJoin('dan', {}, MON), { ok: true, joined: true });
      const lodge = (await c.view('dan', MON))!;
      assert.deepEqual([lodge.official, lodge.role, lodge.members.length], [true, 'member', 1]);
      assert.equal((await c.quickJoin('cat', {}, MON)).ok, true);
      assert.equal((await c.view('cat', MON))!.members.length, 2);
      assert.deepEqual(await c.quickJoin('cat', {}, MON), { ok: false, reason: 'in-clan' });
      await c.leave('cat', MON);
      await c.leave('dan', MON);
      assert.ok(await doc(lodge.id), 'a lodge stays open when empty');
      assert.equal((await c.quickJoin('dan', {}, MON)).ok, true);
      assert.equal((await c.view('dan', MON))!.role, 'member');
    });

    it('roles: who may do what', async () => {
      const id = await make();
      for (const u of ['ben', 'cat', 'dan']) await c.join(u, id, MON);
      assert.deepEqual(await c.setRole('ben', 'cat', 'co'), { ok: false, reason: 'no' });
      assert.deepEqual(await c.setRole('ann', 'ben', 'co'), { ok: true });
      assert.deepEqual(await c.remove('ben', 'ann', MON), { ok: false, reason: 'no' });
      assert.deepEqual(await c.remove('cat', 'dan', MON), { ok: false, reason: 'no' });
      assert.deepEqual(await c.remove('ben', 'dan', MON), { ok: true });
      assert.equal(await c.view('dan', MON), null);
      assert.deepEqual(await c.edit('ben', {}), { ok: false, reason: 'no' });
      assert.deepEqual(await c.setRole('ann', 'cat', 'leader'), { ok: true });
      assert.deepEqual(await roles(id), { ann: 'co', ben: 'co', cat: 'leader' });
      assert.equal(MAX_COLEADERS, 3);
    });

    it('a leader who leaves, or stays away, hands over; the last one closes', async () => {
      const id = await make();
      await c.join('ben', id, MON);
      await c.join('cat', id, MON + 1);
      await c.setRole('ann', 'cat', 'co');
      const later = MON + (AWAY_DAYS + 1) * DAY_MS;
      await c.view('ben', later);
      assert.deepEqual(await roles(id), { ann: 'member', ben: 'leader', cat: 'co' }, 'cat was away as well');
      await c.leave('ben', later);
      const r = await roles(id);
      assert.equal(Object.values(r).filter((x) => x === 'leader').length, 1);
      await c.leave('ann', later);
      await c.leave('cat', later);
      assert.equal(await doc(id), null);
      assert.deepEqual(await c.find('dan', {}), []);
      assert.deepEqual(await c.leave('cat', later), { ok: true });
    });

    it('the chest: league points fill it, one point opens it, once', async () => {
      const id = await make();
      await c.join('ben', id, MON);
      await play('ann', 60, MON + HOUR);
      assert.deepEqual(await c.openChest('ann', false, MON + HOUR), { ok: false, reason: 'nothing' }, 'not full');
      const v = (await c.view('ann', MON + HOUR))!;
      assert.deepEqual([v.chest.points, v.chest.mine, v.chest.goals[0]], [60, 60, CHEST_GOALS[0] * 2]);
      await play('ben', 0, MON + HOUR);
      assert.deepEqual(await c.openChest('ben', false, MON + HOUR), { ok: false, reason: 'nothing' });
      await play('ann', 40, MON + 2 * HOUR);
      const next = MON + 7 * DAY_MS;
      await c.view('ann', next);
      const goals = (await c.view('ann', next))!.chest.goals;
      assert.equal(goals[0], CHEST_GOALS[0] * 2, 'two members now');
      assert.deepEqual(await c.openChest('ann', true, next), { ok: true, stars: CHEST_STARS[0] + TOP_STARS });
      assert.deepEqual(await c.openChest('ann', true, next), { ok: false, reason: 'nothing' });
      assert.equal((await s.inbox('ann')).filter((i) => i.kind === 'chest').length, 1);
    });

    it('points arrive the same week as the goal was set', async () => {
      const id = await make();
      await play('ann', 90, MON + HOUR);
      await play('ann', 50, MON + 2 * HOUR);
      const v = (await c.view('ann', MON + 2 * HOUR))!;
      assert.equal(v.xp, 2, 'two tiers');
      assert.deepEqual(await c.openChest('ann', false, MON + 2 * HOUR), { ok: true, stars: CHEST_STARS[0] + CHEST_STARS[1] });
      assert.equal((await doc(id))!.chest.taken.ann.length, 2);
      // Someone joins: the goals grow, what is reached stays.
      await c.join('ben', id, MON + 3 * HOUR);
      const w = (await c.view('ann', MON + 3 * HOUR))!;
      assert.deepEqual([w.chest.tiers, w.chest.goals[1]], [2, CHEST_GOALS[1] * 2]);
      await play('ann', 10, MON + 3 * HOUR);
      assert.equal((await c.view('ann', MON + 3 * HOUR))!.xp, 2);
    });

    it('leaving a clan: the new chest is mine from next week', async () => {
      await make();
      await play('ann', 60, MON + HOUR);
      await c.leave('ann', MON + 2 * HOUR);
      const b = await c.create('ben', { name: 'Star Cats' }, MON);
      assert.ok(b.ok);
      await c.join('ann', b.id, MON + 3 * HOUR);
      await play('ann', 60, MON + 3 * HOUR);
      await play('ben', 60, MON + 3 * HOUR);
      assert.equal((await c.view('ann', MON + 3 * HOUR))!.chest.mine, 0);
      assert.deepEqual(await c.openChest('ann', false, MON + 3 * HOUR), { ok: false, reason: 'nothing' });
      await play('ann', 60, MON + 7 * DAY_MS + HOUR);
      assert.equal((await c.view('ann', MON + 7 * DAY_MS + HOUR))!.chest.mine, 60);
    });

    it('help: ask, give up to two each, done when full', async () => {
      const id = await make();
      for (const u of ['ben', 'cat', 'dan']) await c.join(u, id, MON);
      assert.deepEqual(await c.askHelp('ann', 'diamonds', MON), { ok: false, reason: 'no' });
      assert.deepEqual(await c.askHelp('ann', 'pearl', MON), { ok: true });
      assert.deepEqual(await c.askHelp('ann', 'sand', MON + 1), { ok: false, reason: 'too-soon' });
      const h = (await c.view('ben', MON))!.help[0];
      assert.deepEqual([h.item, h.need, h.got, h.uid], ['pearl', HELP.pearl, 0, 'ann']);
      assert.deepEqual(await c.giveHelp('ann', h.id, MON), { ok: false, reason: 'gone' });
      assert.deepEqual(await c.giveHelp('ben', h.id, MON), { ok: true, item: 'pearl', kindness: 1 });
      assert.deepEqual(await c.giveHelp('ben', h.id, MON), { ok: true, item: 'pearl', kindness: 2 });
      assert.deepEqual(await c.giveHelp('ben', h.id, MON), { ok: false, reason: 'enough' });
      for (const u of ['cat', 'cat', 'dan']) assert.equal((await c.giveHelp(u, h.id, MON)).ok, true);
      assert.deepEqual(await c.giveHelp('dan', h.id, MON), { ok: false, reason: 'gone' });
      const got = (await s.inbox('ann')).filter((i) => i.kind === 'help');
      assert.equal(got.length, HELP.pearl);
      assert.equal(new Set(got.map((i) => i.id)).size, HELP.pearl);
      assert.deepEqual(await c.askHelp('ann', 'sand', MON + HELP_EVERY_MS), { ok: true });
      assert.equal((await c.view('ben', MON + HELP_EVERY_MS + HELP_KEEP_MS))!.help.length, 0);
    });

    it('a blocked clanmate has no name', async () => {
      const id = await make();
      await c.join('ben', id, MON);
      await s.block('ann', 'ben', MON);
      const ben = (await c.view('ann', MON))!.members.find((m) => m.uid === 'ben')!;
      assert.equal(ben.name, '');
    });
  });
}
