import { strict as assert } from 'node:assert';
import { describe, it } from 'node:test';
import { checkName, dreamName, hasContact, isClean } from '../src/filter';

describe('the word filter', () => {
  it('lets real names and everyday words through', () => {
    for (const t of [
      'Harshit', 'Akshita', 'Rakshit', 'Nigam', 'Pornima', 'Brandi', 'Claude', 'Cassandra', 'Classy Fox',
      'Bassam', 'Scunthorpe', 'Dickson', 'Grandin', 'Sextus', 'Anand', 'Lundberg', 'आशा', 'Priya', 'José',
      'Sleepy Otter 455', 'Moon 717', 'push it now', 'good luck this week', 'Need pearls!', 'i am a fan',
      'got 120 shells and 45 pearls',
    ]) assert.equal(isClean(t), true, t);
  });
  it('stops bad words, also when dressed up', () => {
    for (const t of ['fuck', 'FUCK you', 'f u c k', 'f.u.c.k', 'fuuuuck', 'motherfucker', 'sh1t', '$hit', 'b!tch', 'a$$', 'aSSS',
      'madarchod', 'MadarCh0d', 'chutiya', 'bhenchod', 'randi', 'चूतिया', 's e x', 'fu\u200bck']) {
      assert.equal(isClean(t), false, t);
    }
  });
  it('takes more words from the settings', () => {
    assert.equal(isClean('blorp'), true);
    assert.equal(isClean('Blorp', ['blorp']), false);
  });
  it('stops links, addresses, phone numbers and handles', () => {
    for (const t of ['https://x.y', 'see www.foo', 'foo.com', 'foo (dot) com', 'a@b', 'me @asha', 'whatsapp me',
      '98765 43210', '+91-98765-43210', '9 8 7 6 5 4 3', '९८७६५४३२१०', 'my insta']) assert.equal(hasContact(t), true, t);
    for (const t of ['12 of 30', 'level 1000', 'I got 5. In a day', 'hm.. ok']) assert.equal(hasContact(t), false, t);
  });
});

describe('names', () => {
  it('are tidied and measured in letters', () => {
    assert.deepEqual(checkName('  Asha   M '), { ok: true, name: 'Asha M' });
    assert.deepEqual(checkName('ab'), { ok: false, reason: 'too-short' });
    assert.deepEqual(checkName('x'.repeat(21)), { ok: false, reason: 'too-long' });
    for (const t of [42, null, '<b>hi</b>', '1234', 'a\nb{}']) assert.deepEqual(checkName(t), { ok: false, reason: 'letters' });
  });
  it('can not pose as the game', () => {
    for (const t of ['Luma', 'Dreamloom Admin', 'Official Fox']) assert.deepEqual(checkName(t), { ok: false, reason: 'not-allowed' });
  });
  it('every suggested name passes', () => {
    for (let i = 0; i < 5000; i++) {
      const n = dreamName(Math.random);
      assert.deepEqual(checkName(n), { ok: true, name: n });
    }
  });
});
