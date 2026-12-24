import assert from 'node:assert/strict';
import { beforeEach, describe, it } from 'node:test';
import { socialActions } from '../src/api';
import { Push } from '../src/push';
import { DAY_MS } from '../src/social';
import type { Doc, Store } from '../src/store';
import { backends } from './backends';

const NOON = Date.UTC(2027, 2, 10, 12);
const HOUR = 3_600_000;
const FID = 'abcdefghij0123456789_-';

for (const b of backends) {
  describe(`notifications (${b.name})`, () => {
    let store: Store;
    let push: Push;
    let act: (uid: string, what: string, data?: Doc, now?: number) => Promise<Doc>;
    const does = async (uid: string, what: string, data: Doc = {}, now = NOON) =>
      push.note(uid, what, data, await act(uid, what, data, now), now);

    beforeEach(async () => {
      store = await b.make();
      push = new Push(store);
      const actions = socialActions(store);
      act = async (uid, what, data = {}, now = NOON) => (await actions[what](uid, data, now)) as Doc;
      for (const u of ['ann', 'ben', 'cat']) await act(u, 'hello');
    });

    it('nobody hears anything before switching it on', async () => {
      assert.equal(await does('ann', 'addPlayer', { uid: 'ben' }), null);
    });

    it('a request, a yes and a gift, one a day', async () => {
      await act('ben', 'pushTo', { fid: FID, offset: 0 });
      await act('ann', 'pushTo', { fid: `${FID}2`, offset: 0 });
      const asked = await does('ann', 'addPlayer', { uid: 'ben' });
      assert.equal(asked?.fid, FID);
      assert.match(asked!.title, /wants to be friends$/);
      const yes = await does('ben', 'answer', { uid: 'ann', yes: true });
      assert.equal(yes?.uid, 'ann');
      assert.match(yes!.title, /are friends$/);
      assert.equal(await does('ann', 'sendGift', { uid: 'ben' }), null, 'one a day');
      const gift = await does('ann', 'sendGift', { uid: 'ben' }, NOON + DAY_MS);
      assert.match(gift!.title, /^A gift from /);
      assert.equal(await does('ann', 'sendGift', { uid: 'ben' }, NOON + DAY_MS), null, 'the gift was refused');
    });

    it('by friend code too', async () => {
      await act('ben', 'pushTo', { fid: FID, offset: 0 });
      const code = ((await act('ben', 'hello')).me as Doc).code;
      assert.equal((await does('ann', 'addByCode', { code }))?.uid, 'ben');
    });

    it('quiet at night in their time zone, and while they play', async () => {
      await act('ben', 'pushTo', { fid: FID, offset: 11 * 60 });
      assert.equal(await does('ann', 'addPlayer', { uid: 'ben' }), null, '23:00 there');
      await act('ben', 'pushTo', { fid: FID, offset: 0 });
      await act('ben', 'ping', { offset: 0 }, NOON + HOUR);
      assert.equal(await does('cat', 'addPlayer', { uid: 'ben' }, NOON + HOUR + 60_000), null, 'playing');
    });

    it('a blocked player reaches nobody, and is not told', async () => {
      await act('ben', 'pushTo', { fid: FID, offset: 0 });
      await act('ben', 'block', { uid: 'ann' });
      assert.equal(await does('ann', 'addPlayer', { uid: 'ben' }), null);
    });

    it('a no is never announced', async () => {
      await act('ann', 'pushTo', { fid: FID, offset: 0 });
      await act('ann', 'addPlayer', { uid: 'ben' });
      assert.equal(await does('ben', 'answer', { uid: 'ann', yes: false }), null);
    });

    it('off, a dead address, and switching off and on for more', async () => {
      const kept = () => store.run((tx) => tx.get('push', 'ben'));
      await act('ben', 'pushTo', { fid: FID, offset: 1e9 });
      assert.equal((await kept())?.offset, 840);
      await push.gone('ben', 'another');
      assert.ok(await kept());
      await push.gone('ben', FID);
      assert.equal(await kept(), null);
      await act('ben', 'pushTo', { fid: FID, offset: 0 });
      assert.ok(await does('ann', 'addPlayer', { uid: 'ben' }));
      await act('ben', 'pushTo', { fid: `${FID}3`, offset: 0 });
      assert.equal(await does('cat', 'addPlayer', { uid: 'ben' }), null, 'a new address, the same day');
      for (const fid of [null, 5, 'short', 'has a space in it, so no address']) {
        await act('ben', 'pushTo', { fid: FID, offset: 0 });
        assert.deepEqual(await act('ben', 'pushTo', { fid }), { ok: true, on: false });
        assert.equal(await kept(), null);
      }
      await act('ben', 'pushTo', { fid: FID, offset: 0 });
      await act('ben', 'deleteMe');
      assert.equal(await kept(), null);
    });
  });
}
