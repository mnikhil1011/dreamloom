import { strict as assert } from 'node:assert';
import { beforeEach, describe, it } from 'node:test';
import { BUSY, Chat, FOREVER, GAP_MS, HIDE_AT, HOUR_MAX, KEEP, KEEP_MS, REPORTS_A_DAY, SLOW_GAP_MS, type RoomView } from '../src/chat';
import { Clans } from '../src/clans';
import { Kindness } from '../src/kindness';
import { League } from '../src/league';
import { deletePlayer, Review } from '../src/review';
import { DAY_MS, Social } from '../src/social';
import type { Store } from '../src/store';
import { backends } from './backends';

const HOUR = 3600_000;
const T0 = Date.UTC(2027, 2, 10, 6);
const NOW = T0 + 2 * DAY_MS;

for (const backend of backends) {
  describe(`chat (${backend.name})`, () => {
    let store: Store;
    let s: Social;
    let chat: Chat;
    let clans: Clans;
    let review: Review;
    beforeEach(async () => {
      store = await backend.make();
      s = new Social(store);
      chat = new Chat(store);
      clans = new Clans(store);
      review = new Review(store);
      for (const u of ['ann', 'ben', 'cat', 'dan', 'eve']) await meet(u);
    });
    const meet = async (u: string) => {
      await s.hello(u, { dawns: 12 }, T0);
      await chat.accept(u, false, T0);
    };
    const say = (u: string, text: string, now = NOW, room = 'global') => chat.send(u, { room, text }, now);
    const see = async (u: string, now = NOW, room = 'global') => {
      const v = await chat.view(u, room, now);
      assert.ok('msgs' in v, JSON.stringify(v));
      return v as RoomView;
    };
    const why = async (p: Promise<{ ok: boolean }>) => ((await p) as { reason?: string }).reason;
    const lines = async (u: string, now = NOW, room = 'global') => (await see(u, now, room)).msgs.map((m) => m.text ?? m.phrase ?? m.sticker);

    it('a line, a phrase and a sticker arrive for everybody', async () => {
      assert.equal((await say('ann', '  Good   night all ')).ok, true);
      assert.equal((await chat.send('ben', { room: 'global', phrase: 'thanks' }, NOW)).ok, true);
      assert.equal((await chat.send('cat', { room: 'global', sticker: 'moon' }, NOW)).ok, true);
      assert.deepEqual(await lines('dan'), ['Good night all', 'thanks', 'moon']);
      const v = await see('ann');
      assert.deepEqual(v.msgs.map((m) => m.me), [true, false, false]);
      assert.equal('by' in v.msgs[0], false);
    });

    it('who may come in: after a Dawn and a day, 16 and over', async () => {
      await s.hello('fresh', { dawns: 12 }, NOW);
      assert.equal(await why(chat.send('fresh', { room: 'global', phrase: 'hello' }, NOW)), 'new');
      assert.deepEqual(await chat.view('fresh', 'global', NOW), { reason: 'new' });
      await s.hello('early', { dawns: 7 }, T0);
      assert.equal(await why(say('early', 'hi')), 'new');
      await s.hello('young', { dawns: 12 }, T0);
      await chat.accept('young', true, T0);
      await chat.accept('young', false, T0);
      assert.deepEqual(await chat.view('young', 'global', NOW), { reason: 'closed' }, 'the first answer stays');
      await s.hello('norules', { dawns: 12 }, T0);
      assert.equal(await why(say('norules', 'hi')), 'rules');
      assert.equal(await why(chat.send('norules', { room: 'global', phrase: 'hello' }, NOW)), 'rules');
      assert.deepEqual(await chat.view('norules', 'global', NOW), { reason: 'rules' }, 'nor a look before the age question');
    });

    it('clan chat: members only; the young with phrases', async () => {
      const r = await clans.create('ann', { name: 'Moon Owls' }, NOW);
      assert.ok(r.ok);
      assert.equal(await why(say('ben', 'let me in', NOW, 'clan')), 'closed');
      await s.hello('young', { dawns: 12 }, T0);
      await chat.accept('young', true, T0);
      await clans.join('young', r.id, NOW);
      assert.equal(await why(say('young', 'hello', NOW, 'clan')), 'young');
      assert.equal((await chat.send('young', { room: 'clan', phrase: 'hello' }, NOW)).ok, true);
      assert.deepEqual(await lines('ann', NOW, 'clan'), ['hello']);
      assert.deepEqual(await lines('ben'), []);
      for (const room of ['nowhere', null, 'clan_x', '__proto__']) {
        assert.equal(await why(chat.send('ann', { room, phrase: 'hello' }, NOW + 9999)), 'closed');
      }
    });

    it('nothing bad gets through', async () => {
      const bad = {
        words: ['you b1tch', 'f u c k', 'chutiya'],
        contact: ['write me a@b.com', 'www.free-stars.com', 'call 98765 43210', 'add me on whatsapp', 't.me/abc', 'insta @someone'],
      };
      for (const [reason, lines] of Object.entries(bad)) {
        for (const [i, text] of lines.entries()) assert.equal(await why(say('ann', text, NOW + i * HOUR)), reason, text);
      }
      assert.deepEqual(await lines('ben'), []);
      assert.equal(await why(say('ann', '   ')), 'empty');
      assert.equal(await why(say('ann', 'x'.repeat(121))), 'too-long');
      assert.equal(await why(chat.send('ann', { room: 'global', phrase: '<b>' }, NOW)), 'empty');
      assert.equal(await why(chat.send('ann', { room: 'global', text: { a: 1 } }, NOW)), 'empty');
    });

    it('not too fast, not twice, not all day', async () => {
      assert.equal((await say('ann', 'one')).ok, true);
      const r = await say('ann', 'two', NOW + 4000);
      assert.deepEqual(r, { ok: false, reason: 'too-soon', wait: GAP_MS.global - 4000 });
      assert.equal(await why(say('ann', 'ONE', NOW + GAP_MS.global)), 'same');
      let sent = 1;
      for (let i = 1; i < 40; i++) if ((await say('ann', `line ${i}`, NOW + i * 60_000)).ok) sent++;
      assert.equal(sent, HOUR_MAX);
      assert.equal((await say('ann', 'an hour later', NOW + HOUR)).ok, true);
    });

    it('a busy room slows down for everyone', async () => {
      await store.run(async (tx) => tx.set('rooms', 'global', {
        msgs: Array.from({ length: BUSY }, (_, i) => ({ id: `m${i}`, uid: 'x', name: 'x', avatar: '', at: NOW - i, text: 'x' })),
      }));
      assert.equal((await say('ann', 'one')).ok, true);
      assert.equal((await see('ann')).gap, SLOW_GAP_MS);
      assert.equal(await why(say('ann', 'two', NOW + GAP_MS.global + 1)), 'too-soon');
      assert.equal((await say('ann', 'two', NOW + SLOW_GAP_MS)).ok, true);
    });

    it('old lines fall away, by number and by age', async () => {
      await store.run(async (tx) => tx.set('rooms', 'global', {
        msgs: Array.from({ length: KEEP.global }, (_, i) => ({ id: `m${i}`, uid: 'x', name: 'x', avatar: '', at: NOW - HOUR, text: `${i}` })),
      }));
      await say('ann', 'new');
      const all = await lines('ben');
      const kept = (await store.run((tx) => tx.get('rooms', 'global')))!.expireAt as Date | { toDate(): Date };
      assert.equal(('toDate' in kept ? kept.toDate() : kept).getTime(), NOW + KEEP_MS.global);
      assert.deepEqual([all.length, all[0], all.at(-1)], [KEEP.global, '1', 'new']);
      assert.deepEqual(await lines('ben', NOW + KEEP_MS.global - 1), ['new']);
    });

    it('two at the same moment are both kept', async () => {
      await Promise.all([say('ann', 'me'), say('ben', 'me too')]);
      assert.equal((await lines('cat')).length, 2);
    });

    it('a block hides both from each other, until it ends', async () => {
      await say('ann', 'from ann');
      await say('ben', 'from ben');
      await s.block('ann', 'ben', NOW);
      assert.deepEqual(await lines('ann'), ['from ann']);
      assert.deepEqual(await lines('ben'), ['from ben']);
      assert.equal((await lines('cat')).length, 2);
      assert.equal(JSON.stringify(await s.list('ben', NOW)).includes('shut'), false, 'and he is not told');
      await s.unblock('ann', 'ben', NOW);
      assert.equal((await lines('ben')).length, 2);
    });

    it('a report hides it for me, three hide it for all', async () => {
      const r = await say('ann', 'something mean');
      assert.ok(r.ok);
      const report = (u: string) => chat.report(u, { room: 'global', id: r.id, why: 'rude' }, NOW);
      assert.deepEqual(await report('ann'), { ok: false, reason: 'gone' }, 'not my own');
      await report('ben');
      await report('ben');
      assert.deepEqual(await lines('ben'), []);
      assert.equal((await lines('eve')).length, 1);
      await report('cat');
      assert.equal((await lines('eve')).length, 1);
      await report('dan');
      assert.deepEqual(await lines('eve'), []);
      assert.equal(HIDE_AT, 3);
      const [q] = await review.queue(NOW);
      assert.deepEqual([q.count, q.text, q.why, q.uid], [3, 'something mean', ['rude'], 'ann']);
      assert.equal(JSON.stringify(q).includes('ben'), false, 'who reported stays secret');
      assert.deepEqual(await review.act(q.id, 'dismiss', NOW), { ok: true });
      assert.equal((await lines('eve')).length, 1, 'back again');
      assert.deepEqual(await review.queue(NOW), []);
    });

    it('a message the owner found fine is not hidden by the same people again', async () => {
      const r = await say('ann', 'nothing wrong here');
      assert.ok(r.ok);
      const report = (u: string) => chat.report(u, { room: 'global', id: r.id }, NOW);
      for (const u of ['ben', 'cat', 'dan']) await report(u);
      await review.act(`msg-${r.id}`, 'dismiss', NOW);
      for (const u of ['ben', 'cat', 'dan']) await report(u);
      assert.deepEqual(await lines('ben'), [], 'gone for the one who reports it');
      assert.equal((await lines('eve')).length, 1, 'but not for everybody');
      assert.deepEqual(await review.queue(NOW), []);
      // Somebody new brings it back to the owner.
      await report('eve');
      assert.equal((await review.queue(NOW)).length, 1);
    });

    it('nobody can flood the queue', async () => {
      for (let i = 0; i < REPORTS_A_DAY; i++) assert.equal((await chat.report('ann', { uid: 'ben' }, NOW)).ok, true);
      assert.deepEqual(await chat.report('ann', { uid: 'cat' }, NOW), { ok: false, reason: 'enough' });
      assert.equal((await chat.report('ann', { uid: 'cat' }, NOW + DAY_MS)).ok, true);
      for (const bad of [{}, { uid: 'eve' }, { uid: '../x' }, { clan: 'nothere' }, { room: 'global', id: 'zzz' }]) {
        assert.deepEqual(await chat.report('eve', bad as never, NOW), { ok: false, reason: 'gone' });
      }
    });

    it('the ladder: a warning, a day, a week, for good; strikes fade', async () => {
      let n = 0;
      const offend = async (now: number) => {
        const r = await say('ann', `mean line ${'abcdefg'[n++]}`, now);
        assert.ok(r.ok, JSON.stringify(r));
        await chat.report('ben', { room: 'global', id: r.id }, now);
        await review.act(`msg-${r.id}`, 'remove', now);
        assert.equal((await lines('cat', now)).length, 0);
      };
      await offend(NOW);
      let v = await see('ann');
      assert.deepEqual([v.mutedUntil, v.warned], [0, true]);
      await offend(NOW + HOUR);
      assert.equal(await why(say('ann', 'let me', NOW + 2 * HOUR)), 'muted');
      assert.equal((await chat.send('ann', { room: 'global', phrase: 'sorry' }, NOW + 2 * HOUR)).ok, true);
      await store.run(async (tx) => tx.delete('rooms', 'global'));
      const third = NOW + DAY_MS + 2 * HOUR;
      await offend(third);
      v = await see('ann', third);
      assert.equal(v.mutedUntil, third + 7 * DAY_MS);
      await offend(third + 8 * DAY_MS);
      assert.equal((await see('ann', third + 9 * DAY_MS)).mutedUntil, FOREVER);
      // Somebody else, half a year apart: a warning each time.
      for (const at of [NOW, NOW + 180 * DAY_MS]) {
        await store.run(async (tx) => tx.delete('rooms', 'global'));
        const r = await say('dan', at === NOW ? 'oops' : 'oops again', at);
        assert.ok(r.ok);
        await chat.report('ben', { room: 'global', id: r.id }, at);
        await review.act(`msg-${r.id}`, 'remove', at);
        assert.equal((await see('dan', at)).mutedUntil, 0);
      }
    });

    it('a ban is at once; a reported name is replaced; so is a clan’s', async () => {
      await s.setName('eve', 'Grumpy Eve', NOW);
      await chat.report('ann', { uid: 'eve', why: 'rude' }, NOW);
      const r = await clans.create('dan', { name: 'Odd Clan', about: 'odd words' }, NOW);
      assert.ok(r.ok);
      await chat.report('ann', { clan: r.id }, NOW);
      assert.equal((await review.queue(NOW)).length, 2);
      await review.act('player-eve', 'ban', NOW);
      await review.act(`clan-${r.id}`, 'remove', NOW);
      assert.equal(await why(say('eve', 'hey')), 'muted');
      assert.notEqual((await s.hello('eve', {}, NOW)).me.name, 'Grumpy Eve');
      const clan = (await clans.view('dan', NOW))!;
      assert.match(clan.name, /^Clan \d{4}$/);
      assert.equal(clan.about, '');
      assert.equal((await clans.find('ann', { words: 'odd' })).length, 0);
      for (const [id, what] of [['nothere', 'ban'], ['player-eve', 'explode'], [null, 'ban'], ['../x', 'remove']]) {
        assert.deepEqual(await review.act(id, what, NOW), { ok: false });
      }
    });

    it('one report is one strike, however often the button is pressed', async () => {
      const r = await say('ann', 'something mean');
      assert.ok(r.ok);
      await chat.report('ben', { room: 'global', id: r.id }, NOW);
      for (let i = 0; i < 4; i++) assert.deepEqual(await review.act(`msg-${r.id}`, 'remove', NOW), { ok: true });
      const v = await see('ann');
      assert.deepEqual([v.warned, v.mutedUntil], [true, 0], 'a warning, no mute');
    });

    it('a replaced name is gone from the lines said with it too', async () => {
      await s.setName('eve', 'Grumpy Eve', NOW);
      await clans.create('eve', { name: 'Moon Owls' }, NOW);
      await say('eve', 'hello all');
      await say('eve', 'hello clan', NOW, 'clan');
      await say('ann', 'hi eve');
      await chat.report('ann', { uid: 'eve' }, NOW);
      await review.act('player-eve', 'remove', NOW);
      for (const [u, room] of [['ben', 'global'], ['eve', 'clan']]) {
        const v = await see(u, NOW, room);
        assert.equal(JSON.stringify(v).includes('Grumpy'), false, room);
      }
      assert.equal((await see('ben')).msgs.length, 2);
    });

    it('acting on a report about a deleted player makes no new record of them', async () => {
      await chat.report('ann', { uid: 'eve' }, NOW);
      await deletePlayer(store, 'eve', NOW);
      assert.deepEqual(await review.act('player-eve', 'ban', NOW), { ok: true });
      for (const col of ['profiles', 'safety']) assert.equal(await store.run((tx) => tx.get(col, 'eve')), null, col);
      assert.deepEqual(await review.queue(NOW), []);
    });

    it('only addresses on the list may review', async () => {
      assert.equal(await review.isAdmin('owner@example.com'), false);
      await store.run(async (tx) => tx.set('config', 'admins', { emails: ['Owner@example.com'] }));
      assert.equal(await review.isAdmin('owner@example.com'), true);
      for (const no of ['other@example.com', '', undefined, null, 5]) assert.equal(await review.isAdmin(no), false);
    });

    it('deleting an account finds what was left behind elsewhere', async () => {
      const kind = new Kindness(store);
      const r = await clans.create('ann', { name: 'Moon Owls' }, NOW);
      assert.ok(r.ok);
      await clans.join('ben', r.id, NOW);
      await say('ben', 'ben was here', NOW, 'clan');
      await kind.sparkle('ben', 'ann', NOW); // clanmates, not friends
      await s.block('ben', 'cat', NOW);
      await s.hello('new', {}, NOW);
      const code = (await s.hello('ben', {}, NOW)).me.code!;
      assert.equal((await s.applyInvite('new', code, NOW)).ok, true);
      await clans.leave('ben', NOW); // the lines stay in the room of a clan they left
      await deletePlayer(store, 'ben', NOW);

      assert.deepEqual(await lines('ann', NOW, 'clan'), []);
      assert.deepEqual((await kind.visitors('ann', NOW)).visitors, []);
      for (const [col, id] of [['rooms', `clan_${r.id}`], ['social', 'cat'], ['players', 'new']]) {
        assert.equal(JSON.stringify(await store.run((tx) => tx.get(col, id))).includes('ben'), false, col);
      }
      const other = (await s.hello('cat', {}, NOW)).me.code!;
      assert.deepEqual(await s.applyInvite('new', other, NOW), { ok: false, reason: 'already-applied' });
    });

    it('a clanmate who deletes their account leaves the list of visitors', async () => {
      const r = await clans.create('ann', { name: 'Moon Owls' }, NOW);
      assert.ok(r.ok);
      await clans.join('ben', r.id, NOW);
      await new Kindness(store).sparkle('ben', 'ann', NOW);
      await deletePlayer(store, 'ben', NOW);
      assert.equal(JSON.stringify(await store.run((tx) => tx.get('towns', 'ann'))).includes('ben'), false);
    });

    it('deleting an account leaves nothing of it', async () => {
      const r = await clans.create('ann', { name: 'Moon Owls' }, NOW);
      assert.ok(r.ok);
      await clans.join('ben', r.id, NOW);
      await s.addByUid('ann', 'ben', NOW);
      await s.answer('ben', 'ann', true, NOW);
      await s.addByUid('ann', 'cat', NOW);
      await s.block('dan', 'ann', NOW);
      await say('ann', 'I was here');
      await say('ann', 'here too', NOW, 'clan');
      await new Kindness(store).sparkle('ann', 'ben', NOW);
      const l = new League(store);
      for (const u of ['ann', 'ben']) {
        await l.score(u, { missions: 1 }, NOW);
        await l.score(u, { missions: 3 }, NOW);
      }
      const code = (await s.hello('ann', {}, NOW)).me.code!;
      assert.deepEqual(await deletePlayer(store, 'ann', NOW), { ok: true });

      for (const col of ['players', 'profiles', 'social', 'inbox', 'towns', 'rank', 'referrals', 'activity', 'safety', 'push']) {
        assert.equal(await store.run((tx) => tx.get(col, 'ann')), null, col);
      }
      assert.equal(await store.run((tx) => tx.get('codes', code)), null);
      assert.deepEqual(await lines('ben'), []);
      assert.deepEqual(await lines('ben', NOW, 'clan'), []);
      const clan = (await clans.view('ben', NOW))!;
      assert.deepEqual([clan.members.length, clan.role], [1, 'leader']);
      const list = await s.list('ben', NOW);
      assert.equal(list.friends.length + list.asking.length + list.asked.length, 0);
      assert.equal((await s.list('dan', NOW)).blocked.length, 0);
      assert.equal((await new Kindness(store).visitors('ben', NOW)).visitors.length, 0);
      const league = await l.score('ben', { missions: 3 }, NOW);
      assert.equal(league.rows.filter((x) => !x.folk).length, 1);
      await deletePlayer(store, 'ann', NOW);
    });
  });
}
