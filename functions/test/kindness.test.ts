import { strict as assert } from 'node:assert';
import { beforeEach, describe, it } from 'node:test';
import { actionOf, socialActions, type Action } from '../src/api';
import { GIFTS_A_DAY, GIFT_ROOM, KIND_SHOP, Kindness, LEVELS, TOWN_EVERY_MS, TOWN_MAX, WATER_ROOM } from '../src/kindness';
import { DAY_MS, Social } from '../src/social';
import type { Store } from '../src/store';
import { backends } from './backends';

// A Wednesday.
const T0 = Date.UTC(2027, 2, 10, 6);

for (const backend of backends) {
  describe(`gifts and visits (${backend.name})`, () => {
    let store: Store;
    let s: Social;
    let k: Kindness;
    const code: Record<string, string> = {};
    beforeEach(async () => {
      store = await backend.make();
      s = new Social(store);
      k = new Kindness(store);
      for (const u of ['alice', 'bob', 'carol']) code[u] = (await s.hello(u, {}, T0)).me.code!;
      await pals('alice', 'bob');
    });
    const pals = async (a: string, b: string) => {
      await s.addByUid(a, b, T0);
      await s.answer(b, a, true, T0);
    };
    const friend = async (u: string, now = T0) => (await s.list(u, now)).friends[0];

    it('one gift a day to a friend; the giver gets a token', async () => {
      assert.deepEqual(await k.sendGift('alice', 'bob', 'heart', T0), { ok: true, kindness: 1, level: 1 });
      assert.deepEqual(await k.sendGift('alice', 'bob', 'heart', T0 + 5), { ok: false, reason: 'sent' });
      const [g] = await s.inbox('bob');
      assert.deepEqual([g.kind, g.sticker, g.minutes, g.from], ['gift', 'heart', 2, (await friend('bob')).name]);
      assert.equal((await friend('alice')).gift, false);
      assert.equal((await friend('bob')).gift, true, 'he can still send one back');
      assert.equal((await k.sendGift('alice', 'bob', 'nonsense', T0 + DAY_MS)).ok, true);
      assert.equal((await s.inbox('bob'))[1].sticker, 'hug');
      assert.equal((await k.sendGift('alice', 'bob', 'hug', T0 + 3 * DAY_MS)).ok, true);
      assert.equal((await s.inbox('bob'))[2].minutes, 4, 'Saturday: twice the dust');
    });

    it('only friends, and not after a block', async () => {
      for (const u of ['carol', 'alice', 'nobody', null]) {
        assert.deepEqual(await k.sendGift('alice', u, 'hug', T0), { ok: false, reason: 'not-friends' });
      }
      await s.block('bob', 'alice', T0);
      assert.equal((await k.sendGift('alice', 'bob', 'hug', T0)).ok, false);
      assert.deepEqual(await k.visit('alice', 'bob', T0), { ok: false, reason: 'closed' });
    });

    it('a full box and the daily limit hold', async () => {
      const items = Array.from({ length: GIFT_ROOM }, (_, i) => ({ id: `g${i}`, kind: 'gift', at: 0 }));
      await store.run(async (tx) => tx.set('inbox', 'bob', { items }));
      assert.deepEqual(await k.sendGift('alice', 'bob', 'hug', T0), { ok: false, reason: 'full' });
      await store.run(async (tx) => {
        const d = (await tx.get('social', 'alice'))!;
        const today = Math.floor(T0 / DAY_MS);
        const sent = Object.fromEntries(Array.from({ length: GIFTS_A_DAY }, (_, i) => [`x${i}`, { since: 0, sentDay: today, sent: 1 }]));
        tx.set('social', 'alice', { ...d, friends: { ...(d.friends as object), ...sent } });
      });
      assert.deepEqual(await k.sendGift('alice', 'bob', 'hug', T0), { ok: false, reason: 'enough' });
    });

    it('friendship grows the same on both sides; good friends send two', async () => {
      for (let d = 0; d < 9; d++) {
        await k.sendGift('alice', 'bob', 'hug', T0 + d * DAY_MS);
        await k.sendGift('bob', 'alice', 'hug', T0 + d * DAY_MS);
      }
      const now = T0 + 9 * DAY_MS;
      assert.equal((await friend('alice', now)).points, LEVELS[2]);
      assert.equal((await friend('bob', now)).points, LEVELS[2]);
      assert.deepEqual(await k.sendGift('alice', 'bob', 'hug', now), { ok: true, kindness: 10, level: 3 });
      assert.equal((await k.sendGift('alice', 'bob', 'hug', now)).ok, true);
      assert.deepEqual(await k.sendGift('alice', 'bob', 'hug', now), { ok: false, reason: 'sent' });
      // Making friends again starts anew, with no second gift that day.
      assert.equal(new Set((await s.inbox('bob')).map((i) => i.id)).size, 11);
    });

    it('tokens buy a nightcap once, and only the owner can wear it', async () => {
      const cap = 'cap_kind_gold';
      assert.deepEqual(await k.buy('alice', cap, T0), { ok: false, reason: 'poor' });
      assert.deepEqual(await k.buy('alice', 'toString', T0), { ok: false, reason: 'unknown' });
      assert.notEqual((await s.hello('alice', { avatar: cap }, T0)).me.avatar, cap);
      await store.run(async (tx) => tx.set('social', 'alice', { ...(await tx.get('social', 'alice'))!, kindness: KIND_SHOP[cap] + 1 }));
      assert.deepEqual(await k.buy('alice', cap, T0), { ok: true, kindness: 1, owned: [cap] });
      assert.deepEqual(await k.buy('alice', cap, T0), { ok: true, kindness: 1, owned: [cap] }, 'a retry');
      assert.equal((await s.hello('alice', { avatar: cap }, T0)).me.avatar, cap);
      const l = await s.list('alice', T0);
      assert.deepEqual([l.kindness, l.owned], [1, [cap]]);
    });

    it('a town is seen by friends only, and not sent too often', async () => {
      const town = JSON.stringify({ looms: [1, 2] });
      assert.deepEqual(await k.putTown('bob', town, T0), { ok: true });
      assert.deepEqual(await k.putTown('bob', town, T0 + 1), { ok: false, reason: 'too-soon' });
      for (const t of ['nope', '[1]', '"x"', 7, JSON.stringify({ a: 'x'.repeat(TOWN_MAX) }), JSON.stringify({ a: 'न'.repeat(TOWN_MAX / 2) })]) {
        assert.deepEqual(await k.putTown('bob', t, T0 + TOWN_EVERY_MS), { ok: false, reason: 'bad' });
      }
      const v = await k.visit('alice', 'bob', T0);
      assert.equal(v.ok && v.town, town);
      assert.deepEqual(v.ok && [v.sparkles, v.sparkled, v.watered, v.friends], [0, false, false, true]);
      assert.deepEqual(await k.visit('carol', 'bob', T0), { ok: false, reason: 'closed' });
      const w = await k.visit('bob', 'alice', T0);
      assert.equal(w.ok && w.town, null, 'no picture sent yet');
    });

    it('a sparkle counts once a day for each visitor', async () => {
      await pals('carol', 'bob');
      assert.deepEqual(await k.sparkle('alice', 'bob', T0), { ok: true, sparkles: 1 });
      assert.deepEqual(await k.sparkle('alice', 'bob', T0), { ok: true, sparkles: 1 });
      assert.deepEqual(await k.sparkle('carol', 'bob', T0), { ok: true, sparkles: 2 });
      assert.deepEqual(await k.sparkle('alice', 'bob', T0 + DAY_MS), { ok: true, sparkles: 3 });
      // A new picture of the town keeps them.
      await k.putTown('bob', '{}', T0 + DAY_MS);
      const l = await k.visitors('bob', T0 + DAY_MS);
      assert.equal(l.sparkles, 3);
      assert.deepEqual(l.visitors.map((v) => [v.uid, v.did]), [['alice', 'sparkle'], ['carol', 'sparkle'], ['alice', 'sparkle']]);
      await s.block('bob', 'carol', T0 + DAY_MS);
      assert.deepEqual((await k.visitors('bob', T0 + DAY_MS)).visitors.map((v) => v.uid), ['alice', 'alice']);
      assert.deepEqual((await k.visitors('bob', T0 + 20 * DAY_MS)).visitors, []);
    });

    it('watering helps both, once a day, three waiting at most', async () => {
      assert.deepEqual(await k.water('alice', 'bob', T0), { ok: true, level: 1 });
      assert.deepEqual(await k.water('alice', 'bob', T0), { ok: false, reason: 'done' });
      assert.deepEqual(await k.water('carol', 'bob', T0), { ok: false, reason: 'closed' });
      assert.deepEqual((await s.inbox('alice')).map((i) => [i.kind, i.minutes]), [['thanks', 2]]);
      for (let d = 1; d < 5; d++) assert.equal((await k.water('alice', 'bob', T0 + d * DAY_MS)).ok, true);
      assert.equal((await s.inbox('bob')).filter((i) => i.kind === 'water').length, WATER_ROOM);
      assert.equal((await friend('bob')).points, 5);
    });

    it('every action answers by its name, and nothing else does', async () => {
      const actions: Record<string, Action> = socialActions(store);
      for (const name of Object.keys(actions)) await actionOf(actions, name)!('alice', {}, T0);
      for (const n of ['constructor', '__proto__', '', 5, undefined]) assert.equal(actionOf(actions, n), null);
    });
  });
}
