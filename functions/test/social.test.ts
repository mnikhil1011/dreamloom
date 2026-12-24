import { strict as assert } from 'node:assert';
import { beforeEach, describe, it } from 'node:test';
import { DAY_MS, MAX_FRIENDS, MAX_INVITED, MAX_REQUESTS, REQUEST_DAYS, Social, STEP_DAY_CAP } from '../src/social';
import type { Store } from '../src/store';
import { backends } from './backends';

const T0 = Date.UTC(2027, 2, 10, 6);
const MIN = 60_000;

for (const backend of backends) {
  describe(`social (${backend.name})`, () => {
    let store: Store;
    let s: Social;
    beforeEach(async () => {
      store = await backend.make();
      s = new Social(store);
    });

    const join = async (uid: string, at = T0): Promise<string> => (await s.hello(uid, {}, at)).me.code!;
    const names = async (uid: string, now = T0) => {
      const l = await s.list(uid, now);
      const ids = (c: Array<{ uid: string }>) => c.map((x) => x.uid).sort();
      return { friends: ids(l.friends), asking: ids(l.asking), asked: ids(l.asked), blocked: ids(l.blocked) };
    };
    const none = { friends: [], asking: [], asked: [], blocked: [] };

    /** Plays [minutes] on the day [day] after T0. */
    const play = async (uid: string, day: number, minutes = 12, data = {}, from = T0) => {
      let r = await s.ping(uid, data, from + day * DAY_MS);
      for (let m = 5; m <= minutes + 4; m += 5) r = await s.ping(uid, data, from + day * DAY_MS + Math.min(m, minutes) * MIN);
      return r;
    };

    describe('profile', () => {
      it('is made once, with a dream name and a code', async () => {
        const a = await s.hello('alice', { town: 40, dawns: 2, islands: 1, avatar: 'keeper_moth', showcase: ['first_dawn'] }, T0);
        assert.match(a.me.name, /^\w+ \w+ \d{3}$/);
        assert.match(a.me.code!, /^DREAM-/);
        assert.equal(a.nameIsFree, true);
        const b = await s.hello('alice', { town: 41 }, T0 + 3 * DAY_MS);
        assert.deepEqual({ ...b.me }, { ...a.me, town: 41 });
      });
      it('nonsense from the phone is cut to size', async () => {
        const { me } = await s.hello('eve', { town: -5, dawns: 'many', islands: 99, avatar: '../x', showcase: [1, 'a', '<b>', 'b', 'c', 'd'] }, T0);
        assert.deepEqual([me.town, me.dawns, me.islands, me.avatar, me.showcase], [0, 0, 3, 'luma', ['a', 'b', 'c']]);
      });
      it('a name is free once, then once a day, and filtered', async () => {
        await join('alice');
        assert.deepEqual(await s.setName('alice', 'fuck', T0), { ok: false, reason: 'not-allowed' });
        assert.deepEqual(await s.setName('alice', 'Asha', T0), { ok: true, name: 'Asha', wasFree: true });
        assert.deepEqual(await s.setName('alice', 'Asha', T0), { ok: true, name: 'Asha', wasFree: true }, 'a retry');
        assert.deepEqual(await s.setName('alice', 'Ravi', T0 + 1), { ok: false, reason: 'too-soon' });
        assert.deepEqual(await s.setName('alice', 'Ravi', T0 + DAY_MS), { ok: true, name: 'Ravi', wasFree: false });
        assert.equal((await s.hello('alice', {}, T0 + DAY_MS)).me.name, 'Ravi');
      });
    });

    describe('friends', () => {
      let a: string;
      let b: string;
      beforeEach(async () => {
        a = await join('alice');
        b = await join('bob');
      });
      it('ask by code, say yes', async () => {
        assert.deepEqual(await s.addByCode('alice', b.toLowerCase(), T0), { ok: true, friends: false });
        assert.deepEqual(await names('alice'), { ...none, asked: ['bob'] });
        assert.deepEqual(await names('bob'), { ...none, asking: ['alice'] });
        assert.deepEqual(await s.addByCode('alice', b, T0), { ok: false, reason: 'already-sent' });
        assert.deepEqual(await s.answer('bob', 'alice', true, T0), { ok: true, friends: true });
        assert.deepEqual(await s.answer('bob', 'alice', true, T0), { ok: true, friends: true }, 'a retry');
        assert.deepEqual(await names('alice'), { ...none, friends: ['bob'] });
        assert.deepEqual(await names('bob'), { ...none, friends: ['alice'] });
        assert.deepEqual(await s.addByCode('bob', a, T0), { ok: false, reason: 'already-friends' });
      });
      it('asking someone who asked you is a yes', async () => {
        await s.addByCode('alice', b, T0);
        assert.deepEqual(await s.addByCode('bob', a, T0), { ok: true, friends: true });
        assert.deepEqual(await names('alice'), { ...none, friends: ['bob'] });
      });
      it('a no is not announced, and nobody can say yes unasked', async () => {
        assert.deepEqual(await s.answer('bob', 'alice', true, T0), { ok: false, reason: 'gone' });
        await s.addByCode('alice', b, T0);
        await s.answer('bob', 'alice', false, T0);
        assert.deepEqual(await names('bob'), none);
        assert.deepEqual(await names('alice'), { ...none, asked: ['bob'] });
      });
      it('requests fade after 14 days', async () => {
        await s.addByCode('alice', b, T0);
        const later = T0 + REQUEST_DAYS * DAY_MS;
        assert.deepEqual(await names('bob', later), none);
        assert.deepEqual(await s.answer('bob', 'alice', true, later), { ok: false, reason: 'gone' });
        assert.equal((await s.addByCode('alice', b, later)).ok, true, 'and can be sent again');
      });
      it('bad codes, your own code and odd ids are refused', async () => {
        assert.deepEqual(await s.addByCode('alice', a, T0), { ok: false, reason: 'own-code' });
        for (const c of ['DREAM-ZZZZ', '../x', null, 7]) assert.deepEqual(await s.addByCode('alice', c, T0), { ok: false, reason: 'invalid' });
        for (const u of ['nobody', 'a/b', '__proto__', null]) assert.deepEqual(await s.addByUid('alice', u, T0), { ok: false, reason: 'invalid' });
        assert.deepEqual(await s.addByUid('alice', 'bob', T0), { ok: true, friends: false });
      });
      it('removing ends it on both sides', async () => {
        await s.addByCode('alice', b, T0);
        await s.answer('bob', 'alice', true, T0);
        await s.remove('bob', 'alice', T0);
        assert.deepEqual(await names('alice'), none);
        assert.deepEqual(await names('bob'), none);
      });
      it('a block ends everything, quietly, until it is lifted', async () => {
        await s.addByCode('alice', b, T0);
        await s.answer('bob', 'alice', true, T0);
        await s.block('bob', 'alice', T0);
        assert.deepEqual(await names('bob'), { ...none, blocked: ['alice'] });
        assert.deepEqual(await names('alice'), none);
        // Alice can ask, learns nothing, and Bob never sees it.
        assert.deepEqual(await s.addByCode('alice', b, T0), { ok: true, friends: false });
        assert.deepEqual(await names('bob'), { ...none, blocked: ['alice'] });
        assert.deepEqual(await s.addByCode('bob', a, T0), { ok: false, reason: 'blocked' });
        await s.unblock('bob', 'alice', T0);
        assert.deepEqual(await s.addByCode('bob', a, T0), { ok: true, friends: false });
      });
      it('the limits hold on both sides', async () => {
        const many = (n: number, v: unknown) => Object.fromEntries(Array.from({ length: n }, (_, i) => [`x${i}`, v]));
        await store.run(async (tx) => tx.set('social', 'alice', { friends: many(MAX_FRIENDS, { since: T0 }), in: {}, out: {}, blocked: {} }));
        assert.deepEqual(await s.addByCode('alice', b, T0), { ok: false, reason: 'full' });
        await s.addByCode('bob', a, T0);
        assert.deepEqual(await s.answer('alice', 'bob', true, T0), { ok: false, reason: 'full' });
        await store.run(async (tx) => tx.set('social', 'bob', { friends: {}, in: {}, out: many(MAX_REQUESTS, T0), blocked: {} }));
        await join('carol');
        assert.deepEqual(await s.addByUid('bob', 'carol', T0), { ok: false, reason: 'too-many' });
      });
    });

    describe('invites', () => {
      it('a link makes friends at once and pays nothing yet', async () => {
        const a = await join('alice');
        await join('bob');
        const r = await s.applyInvite('bob', a, T0);
        assert.equal(r.ok && r.inviter?.uid, 'alice');
        assert.deepEqual(await s.applyInvite('bob', a, T0), r, 'a retry');
        assert.deepEqual(await names('alice'), { ...none, friends: ['bob'] });
        assert.deepEqual([await s.inbox('alice'), await s.inbox('bob')], [[], []]);
      });
      it('refuses own, unknown, second and late codes', async () => {
        const a = await join('alice');
        const c = await join('carol');
        await join('bob');
        assert.deepEqual(await s.applyInvite('alice', a, T0), { ok: false, reason: 'own-code' });
        assert.deepEqual(await s.applyInvite('bob', 'DREAM-ZZZZ', T0), { ok: false, reason: 'invalid' });
        assert.deepEqual(await s.applyInvite('bob', a, T0 + 8 * DAY_MS), { ok: false, reason: 'window-closed' });
        await s.applyInvite('bob', a, T0);
        assert.deepEqual(await s.applyInvite('bob', c, T0), { ok: false, reason: 'already-applied' });
      });
      it('a day counts from 10 minutes, measured here', async () => {
        assert.deepEqual(await play('bob', 0, 9), { minutes: 9, played: 0, inbox: 0 });
        assert.deepEqual(await play('bob', 1, 10), { minutes: 10, played: 1, inbox: 0 });
        // A flood of calls in one second, and calls hours apart, give nothing.
        for (let i = 0; i < 50; i++) await s.ping('eve', {}, T0 + i * 20);
        assert.equal((await s.ping('eve', {}, T0 + 1000)).minutes, 0);
        for (let h = 1; h < 12; h++) assert.equal((await s.ping('eve', {}, T0 + h * 3600_000)).played, 0);
        // Nor does a phone that changes its time zone to get a new day.
        await play('mia', 0, 12, { offset: 330 });
        assert.equal((await play('mia', 0, 12, { offset: 840 }, T0 + 60 * MIN)).played, 1);
      });
      it('pays step by step, both sides, each once', async () => {
        const a = await join('alice');
        await join('bob');
        await s.applyInvite('bob', a, T0);
        const got = async (u: string) => (await s.inbox(u)).map((i) => i.id);
        await play('bob', 0);
        await play('bob', 1);
        assert.deepEqual(await got('bob'), []);
        await play('bob', 2);
        assert.deepEqual(await got('bob'), ['friend-1']);
        assert.deepEqual(await got('alice'), ['invite-bob-1']);
        await play('bob', 3, 12, { dawns: 1, islands: 1 });
        assert.deepEqual(await got('bob'), ['friend-1', 'friend-2']);
        await s.taken('bob', ['friend-1', 'friend-2']);
        await s.taken('alice', ['invite-bob-1']);
        for (let d = 4; d < 7; d++) await play('bob', d);
        assert.deepEqual(await got('bob'), ['friend-3']);
        assert.deepEqual(await got('alice'), ['invite-bob-2', 'invite-bob-3', 'ladder-1']);
        for (let d = 7; d < 16; d++) await play('bob', d);
        assert.deepEqual(await got('bob'), ['friend-3', 'friend-4']);
        assert.equal((await s.inbox('alice')).filter((i) => i.lantern).length, 1);
        assert.deepEqual((await s.invited('alice', T0))[0].steps, [1, 2, 3, 4]);
        assert.equal((await s.hello('alice', {}, T0)).me.badge, 1);
      });
      it('seven days must fall in the first fourteen', async () => {
        const a = await join('alice');
        await join('bob');
        await s.applyInvite('bob', a, T0);
        for (let i = 0; i < 8; i++) await play('bob', i * 3);
        assert.deepEqual((await s.invited('alice', T0))[0], { name: (await s.list('alice', T0)).friends[0].name, steps: [1], played: 8 });
      });
      it('at most 10 friends a day reach a step; the rest are paid the next day', async () => {
        const a = await join('alice');
        const n = STEP_DAY_CAP + 3;
        for (let i = 0; i < n; i++) {
          await join(`f${i}`);
          await s.applyInvite(`f${i}`, a, T0);
          for (let d = 0; d < 3; d++) await play(`f${i}`, d);
        }
        const stars = async () => (await s.inbox('alice')).length;
        assert.equal(await stars(), STEP_DAY_CAP);
        await s.invited('alice', T0 + 2 * DAY_MS + 3600_000);
        assert.equal(await stars(), STEP_DAY_CAP);
        await s.invited('alice', T0 + 3 * DAY_MS);
        assert.equal(await stars(), n);
      });
      it('only 50 friends count for one inviter', async () => {
        const a = await join('alice');
        await store.run(async (tx) => {
          for (let i = 0; i < MAX_INVITED; i++) {
            tx.set('referrals', `o${i}`, { staged: true, inviter: 'alice', time: 0, start: 0, steps: [1], due: [], paid: { 1: 5 } });
          }
        });
        await join('bob');
        await s.applyInvite('bob', a, T0);
        for (let d = 0; d < 3; d++) await play('bob', d);
        assert.deepEqual((await s.inbox('bob')).map((i) => i.id), ['friend-1'], 'the new player still gets theirs');
        assert.deepEqual(await s.inbox('alice'), []);
      });
      it('someone blocked can not become a friend through a link', async () => {
        const a = await join('alice');
        await join('bob');
        await s.block('alice', 'bob', T0);
        assert.equal((await s.applyInvite('bob', a, T0)).ok, true);
        assert.deepEqual(await names('bob'), none);
      });
    });
  });
}
