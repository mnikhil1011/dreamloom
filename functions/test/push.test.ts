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
      (await push.notes(uid, what, data, await act(uid, what, data, now), now))[0] ?? null;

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

    describe('the clan', () => {
      const all = async (uid: string, what: string, data: Doc = {}, now = NOON) =>
        (await push.notes(uid, what, data, await act(uid, what, data, now), now)).sort((a, b) => a.uid.localeCompare(b.uid));

      beforeEach(async () => {
        for (const u of ['ann', 'ben', 'cat', 'dan']) {
          await act(u, 'hello', { dawns: 12, islands: u === 'dan' ? 0 : 1 }, NOON - DAY_MS);
          await act(u, 'score', { totals: { missions: 0 } }, NOON - DAY_MS);
          await act(u, 'pushTo', { fid: `${FID}${u}`, offset: 0 });
        }
        const made = await act('ann', 'makeClan', { name: 'Moon Owls' }, NOON - DAY_MS);
        for (const u of ['ben', 'cat', 'dan']) await act(u, 'joinClan', { id: made.id }, NOON - DAY_MS);
      });

      it('a request goes to those who can have some, once a day', async () => {
        const notes = await all('ann', 'askHelp', { item: 'pearl' });
        assert.deepEqual(notes.map((n) => n.uid), ['ben', 'cat'], 'dan has no Sleepsea yet');
        assert.match(notes[0].title, / needs pearls$/);
        assert.deepEqual(await all('ben', 'askHelp', { item: 'pearl' }), [
          { uid: 'ann', fid: `${FID}ann`, title: notes[0].title.replace(/^.* needs/, `${((await act('ben', 'hello')).me as Doc).name} needs`), body: notes[0].body },
        ], 'cat heard one today');
        assert.deepEqual(await all('ann', 'askHelp', { item: 'pearl' }), [], 'refused: too soon');
      });

      it('nobody hears a request of someone they blocked, or for sand they never saw', async () => {
        await act('ben', 'block', { uid: 'ann' });
        assert.deepEqual((await all('ann', 'askHelp', { item: 'pearl' })).map((n) => n.uid), ['cat']);
        assert.deepEqual(await all('cat', 'askHelp', { item: 'sand' }), []);
      });

      it('a new chest tier: everyone who helped fill it, once', async () => {
        // Four members: the first tier needs 200 points.
        const score = (uid: string, n: number, now = NOON) => all(uid, 'score', { totals: { missions: n } }, now);
        assert.deepEqual(await score('ben', 9), []);
        assert.deepEqual(await score('cat', 9), []);
        const notes = await score('ann', 2);
        assert.deepEqual(notes.map((n) => n.uid), ['ben', 'cat'], 'dan put nothing in');
        assert.equal(notes[0].title, 'Moon Owls: the chest reached tier 1');
        assert.deepEqual(await score('ann', 3), [], 'the same tier');
      });

      it('who left the clan hears no more of it', async () => {
        await act('ben', 'leaveClan', {}, NOON);
        assert.deepEqual((await all('ann', 'askHelp', { item: 'pearl' })).map((n) => n.uid), ['cat']);
      });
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
