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
  it('stops them with a sign after them, a star or a hidden sign inside, doubled, or in the plural', () => {
    for (const t of ['shit!', 'nice ass!', 'sex!!', 'f*ck', 'sh*t', 'f**k you', 'fu\u00adck', 's\u00adhit', 'fuuck', 'biitch',
      'madarrchod', 'dicks', 'cocks', 'fu\u0441k', 's\u0435x', 'kill yourself', 'kys', 'porno', 'boobs', 'चुत', 'गाण्ड']) {
      assert.equal(isClean(t), false, t);
    }
    for (const t of ['hi!', 'class!', 'Bass!', 'pass!', 'thanks!!!', 'wow!!!!', 'Nigeria', 'niggle', 'grass', 'assassin', 'peacock',
      'Titus', 'as!', '*hugs*', 'l*ve it', 'Gandhi', 'Randhir', 'Kutty', 'Annal', 'Аня', 'Νίκος', 'bliss', 'success', 'Hoot hoot']) {
      assert.equal(isClean(t), true, t);
    }
  });
  it('takes more words from the settings', () => {
    assert.equal(isClean('blorp'), true);
    assert.equal(isClean('Blorp', ['blorp']), false);
  });
  it('stops links, addresses, phone numbers and handles', () => {
    for (const t of ['https://x.y', 'see www.foo', 'foo.com', 'foo (dot) com', 'a@b', 'me @asha', 'whatsapp me',
      '98765 43210', '+91-98765-43210', '9 8 7 6 5 4 3', '९८७६५४३२१०', 'my insta']) assert.equal(hasContact(t), true, t);
    for (const t of ['9\ufe0f\u20e38\ufe0f\u20e37\ufe0f\u20e36\ufe0f\u20e35\ufe0f\u20e34\ufe0f\u20e33\ufe0f\u20e3', '98765_43210', '98765 , 43210',
      'in\u00adsta me', 'insta\u200bgram', 'foo . com', 'foo dot com', 'youtu.be/x', 'foo.dev']) assert.equal(hasContact(t), true, t);
    for (const t of ['1,000,000 dreams', '1000/1000', 'level 12, 13, 14, 15', '10:30 to 11:45', 'connect the dot', 'come on. Net gain']) {
      assert.equal(hasContact(t), false, t);
    }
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
