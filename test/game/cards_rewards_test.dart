import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/seeded.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

class _Seq implements RandomSource {
  _Seq(this.values);
  final List<double> values;
  int _i = 0;
  @override
  double nextDouble() => values[_i++ % values.length];
}

final String _spindle = Balance.looms[0].id;
final String _second = Balance.looms[1].id;

GameState _card(GameState s, String id, CardState c) =>
    s.copyWith(cards: {...s.cards, id: c});

void main() {
  group('helper cards', () {
    final base = gameWithLooms(level: 10);

    test('the first card makes level 1; copies pay for levels', () {
      final s = HelperCards.add(base, _spindle, Rarity.common, 1);
      expect(HelperCards.of(s, _spindle), const CardState(level: 1));
      expect(HelperCards.multiplier(s, _spindle), closeTo(1.15, 1e-12));
      expect(HelperCards.copiesForNext(s, _spindle), Cards.copiesToLevel[0]);
      expect(Engine.canLevelUpCard(s, _spindle), isFalse);
      expect(identical(Engine.levelUpCard(s, _spindle), s), isTrue);

      final more = HelperCards.add(s, _spindle, Rarity.common, 2);
      expect(Engine.canLevelUpCard(more, _spindle), isTrue);
      final up = Engine.levelUpCard(more, _spindle);
      expect(HelperCards.of(up, _spindle).level, 2);
      expect(HelperCards.of(up, _spindle).copies, 0);
      expect(up.stats.cardLevelUps, 1);
      expect(HelperCards.multiplier(up, _spindle), closeTo(1.15 * 1.15, 1e-12));
    });

    test('rarer cards bring more copies and raise the rarity', () {
      var s = HelperCards.add(base, _spindle, Rarity.common, 1);
      s = HelperCards.add(s, _spindle, Rarity.epic, 1);
      final c = HelperCards.of(s, _spindle);
      expect(c.rarity, Rarity.epic.index);
      expect(c.copies, Cards.copiesPerCard[Rarity.epic.index]);
      expect(HelperCards.maxLevel(s, c), Cards.maxLevel[2]);
      // A common card later does not lower the rarity.
      s = HelperCards.add(s, _spindle, Rarity.common, 1);
      expect(HelperCards.of(s, _spindle).rarity, Rarity.epic.index);
      expect(HelperCards.helpersOfRarity(s, Rarity.epic.index), 1);
      expect(HelperCards.helpersOfRarity(s, Rarity.legendary.index), 0);
    });

    test('adding nothing, or to an unknown loom, changes nothing', () {
      expect(
        identical(HelperCards.add(base, _spindle, Rarity.rare, 0), base),
        isTrue,
      );
      expect(
        identical(HelperCards.add(base, 'ghost', Rarity.rare, 3), base),
        isTrue,
      );
      expect(HelperCards.multiplier(base, _spindle), 1);
      expect(HelperCards.copiesForNext(base, _spindle), isNull);
      expect(HelperCards.isMaxed(base, _spindle), isFalse);
    });

    test('at the max level the next step is a promotion', () {
      final atMax = _card(
        base,
        _spindle,
        CardState(rarity: 0, level: Cards.maxLevel[0], copies: 100),
      );
      expect(HelperCards.nextIsPromotion(atMax, _spindle), isTrue);
      expect(
        HelperCards.copiesForNext(atMax, _spindle),
        Cards.promoteCopies[0],
      );
      final promoted = HelperCards.levelUp(atMax, _spindle);
      final c = HelperCards.of(promoted, _spindle);
      expect(c.rarity, 1);
      expect(c.level, Cards.maxLevel[0]);
      expect(c.copies, 100 - Cards.promoteCopies[0]);
      expect(HelperCards.nextIsPromotion(promoted, _spindle), isFalse);
    });

    test('a legendary helper at max is maxed; copies are then not wasted', () {
      final maxed = _card(
        base,
        _spindle,
        CardState(rarity: 3, level: Cards.maxLevel[3]),
      );
      expect(HelperCards.isMaxed(maxed, _spindle), isTrue);
      expect(HelperCards.copiesForNext(maxed, _spindle), isNull);
      expect(identical(HelperCards.levelUp(maxed, _spindle), maxed), isTrue);
      // Reward cards skip a maxed helper.
      final onlyOne = gameWithOneLoom(0, level: 5).copyWith(cards: maxed.cards);
      expect(Rewards.cardCandidates(onlyOne), [
        _spindle,
      ]); // all maxed: fall back
      final two = _card(
        gameWithLooms(level: 1),
        _spindle,
        HelperCards.of(maxed, _spindle),
      );
      expect(Rewards.cardCandidates(two), isNot(contains(_spindle)));
    });

    test('a huge level stays finite', () {
      final s = _card(base, _spindle, const CardState(rarity: 3, level: 5000));
      expect(
        HelperCards.multiplier(s, _spindle).isFinite ||
            HelperCards.multiplier(s, _spindle) == double.infinity,
        isTrue,
      );
      final p = Economy.payoutPerCycle(s, 0, boosted: false);
      expect(p.isFinite, isTrue);
      expect(p, greaterThan(0));
    });

    test('nearestLevelUp picks the helper with the fewest missing copies', () {
      expect(HelperCards.nearestLevelUp(base), isNull);
      var s = _card(base, _spindle, const CardState(level: 1, copies: 0));
      s = _card(s, _second, const CardState(level: 1, copies: 1));
      expect(HelperCards.nearestLevelUp(s), _second);
      expect(HelperCards.totalLevels(s), 2);
    });

    test('cards multiply only their own loom, across towns', () {
      final s = _card(base, _second, const CardState(level: 3));
      expect(
        Economy.payoutPerCycle(s, 1, boosted: false),
        closeTo(
          Economy.payoutPerCycle(base, 1, boosted: false) * 1.520875,
          1e-6,
        ),
      );
      expect(
        Economy.payoutPerCycle(s, 0, boosted: false),
        Economy.payoutPerCycle(base, 0, boosted: false),
      );
      // A harbour loom card does nothing in the Village.
      final harbour = _card(
        base,
        Towns.all[1].looms[0].id,
        const CardState(level: 9),
      );
      expect(
        Economy.payoutPerCycle(harbour, 0, boosted: false),
        Economy.payoutPerCycle(base, 0, boosted: false),
      );
    });
  });

  group('rewards', () {
    test('grant adds stars, shards and seeded cards', () {
      final s = gameWithLooms(level: 1);
      const r = Reward(stars: 3, shards: 4, cards: 2);
      final a = Rewards.grant(s, r, 42);
      final b = Rewards.grant(s, r, 42);
      expect(a.stars, s.stars + 3);
      expect(a.shards, 4);
      expect(a.stats.shardsEarned, 4);
      expect(a.cards, b.cards);
      expect(HelperCards.totalLevels(a), inInclusiveRange(1, 2));
      expect(identical(Rewards.grant(s, const Reward(), 1), s), isTrue);
      expect(identical(Rewards.addShards(s, 0), s), isTrue);
    });

    test('cards to a named loom go there', () {
      final s = gameWithLooms(level: 1);
      final g = Rewards.grant(s, const Reward(cards: 3), 1, cardLoom: _second);
      expect(g.cards.keys, [_second]);
      expect(HelperCards.of(g, _second).copies, 2);
    });

    test('with nothing owned, cards go to the first loom', () {
      final s = freshGame().copyWith(
        looms: [for (var i = 0; i < 8; i++) const LoomState()],
      );
      expect(Rewards.cardCandidates(s), [Balance.looms.first.id]);
    });

    test('reward helpers', () {
      const r = Reward(stars: 2, shards: 3, cards: 1);
      expect(r.scaled(1.5), const Reward(stars: 3, shards: 5, cards: 1));
      expect(r.plusCards(2).cards, 3);
      expect(r.isEmpty, isFalse);
      expect(r.hashCode, const Reward(stars: 2, shards: 3, cards: 1).hashCode);
    });
  });

  group('seeded', () {
    test('is deterministic and spread out', () {
      expect(Seeded.hash(1, 2, 3), Seeded.hash(1, 2, 3));
      expect(Seeded.hash(1, 2, 3), isNot(Seeded.hash(1, 2, 4)));
      expect(Seeded.ofString('abc'), Seeded.ofString('abc'));
      expect(Seeded.ofString('abc'), isNot(Seeded.ofString('abd')));
      for (var i = 0; i < 200; i++) {
        expect(Seeded.unit(i), inInclusiveRange(0, 1));
        expect(Seeded.below(7, i), inInclusiveRange(0, 6));
      }
      expect(Seeded.below(0, 5), 0);
      expect(Seeded.hash(-5), greaterThanOrEqualTo(0));
      final p = Seeded.pick(10, 4, 99);
      expect(p.length, 4);
      expect(p.toSet().length, 4);
      expect(
        Seeded.pick(10, 10, 99).toSet(),
        Set.of(List.generate(10, (i) => i)),
      );
    });
  });

  group('lucid moments', () {
    // The third chapter brings them (1.8).
    final plain = gameWithLooms(level: 10, helpers: true);
    final base = plain.copyWith(venues: plain.venues.copyWith(goal: 30));
    final now = t0;
    int at(int seconds) => ms(now) + seconds * 1000;

    test('none before the third chapter', () {
      final s = LucidMoments.tick(plain, now, const FixedRandomSource(0));
      expect(s.lucid.nextMs, 0);
    });

    test('the first tick schedules one 6 to 12 minutes away', () {
      final s = LucidMoments.tick(base, now, const FixedRandomSource(0));
      expect(s.lucid.nextMs, at(Lucid.minSeconds.round()));
      final late = LucidMoments.tick(base, now, const FixedRandomSource(1));
      expect(late.lucid.nextMs, at(Lucid.maxSeconds.round()));
      expect(
        identical(LucidMoments.tick(s, now, const FixedRandomSource(0)), s),
        isTrue,
      );
    });

    test('it shows for 20 s, can be tapped for x7 for 60 s', () {
      var s = LucidMoments.tick(base, now, const FixedRandomSource(0));
      final due = now.add(Duration(seconds: Lucid.minSeconds.round()));
      s = LucidMoments.tick(s, due, const FixedRandomSource(0));
      expect(Engine.lucidVisible(s, due), isTrue);
      expect(
        Engine.lucidVisible(s, due.add(const Duration(seconds: 21))),
        isFalse,
      );
      final tapped = Engine.tapLucid(s, due.add(const Duration(seconds: 5)));
      expect(
        Engine.lucidActive(tapped, due.add(const Duration(seconds: 64))),
        isTrue,
      );
      expect(
        Engine.lucidActive(tapped, due.add(const Duration(seconds: 66))),
        isFalse,
      );
      expect(
        LucidMoments.remaining(tapped, due.add(const Duration(seconds: 35))),
        const Duration(seconds: 30),
      );
      expect(tapped.stats.lucidCaught, 1);
      expect(
        tapped.jarStars * DreamJar.pointsPerStar + tapped.jarPoints,
        DreamJar.pointsPerLucid,
      );
      // Two cards; with no helper close to a level they go to seeded looms.
      expect(
        tapped.cards.values.fold<int>(0, (a, c) => a + c.level + c.copies),
        2,
      );
      expect(LucidMoments.multiplierAt(tapped, ms(due) + 10000), 7);
      expect(LucidMoments.multiplierAt(tapped, ms(due) + 70000), 1);
      // Can't tap twice.
      final again = due.add(const Duration(seconds: 6));
      expect(identical(Engine.tapLucid(tapped, again), tapped), isTrue);
    });

    test('a tap after it fades is refused', () {
      expect(identical(Engine.tapLucid(base, now), base), isTrue);
    });

    test('lucid income is x7 in ticks', () {
      final quiet = base.copyWith(
        nightmareTimer: 1e9,
        lucid: const LucidState(nextMs: 1 << 50),
      );
      final plain = Engine.tick(quiet, 1, now, const FixedRandomSource(0.5));
      final lucid = quiet.copyWith(
        lucid: LucidState(nextMs: 1 << 50, endMs: at(100)),
      );
      final boosted = Engine.tick(lucid, 1, now, const FixedRandomSource(0.5));
      expect(
        boosted.totalEarned - lucid.totalEarned,
        closeTo((plain.totalEarned - quiet.totalEarned) * 7, 1e-3),
      );
    });

    test('a clock that jumps back reschedules', () {
      final far = base.copyWith(lucid: LucidState(nextMs: at(100000)));
      final s = LucidMoments.tick(far, now, const FixedRandomSource(0));
      expect(s.lucid.nextMs, at(Lucid.minSeconds.round()));
      // A visible window stretched by a clock jump is trimmed.
      final stretched = base.copyWith(
        lucid: LucidState(nextMs: at(300), visibleUntilMs: at(5000)),
      );
      final t = LucidMoments.tick(stretched, now, const FixedRandomSource(0));
      expect(t.lucid.visibleUntilMs, at(Lucid.visibleSeconds.round()));
      // A running bonus is never stretched by a reschedule.
      final running = base.copyWith(
        lucid: LucidState(nextMs: at(100000), endMs: at(99999)),
      );
      final r = LucidMoments.tick(running, now, const FixedRandomSource(0));
      expect(r.lucid.endMs, at(Lucid.durationSeconds.round()));
    });

    test('a small clock jump back never stretches a running bonus', () {
      // Tapped, then the clock went back 10 minutes: less than the gap
      // between moments, so the schedule is kept, but x7 must not last
      // eleven minutes.
      final back = base.copyWith(
        lucid: LucidState(nextMs: at(300), endMs: at(600)),
      );
      final t = LucidMoments.tick(back, now, const FixedRandomSource(0));
      expect(t.lucid.endMs, at(Lucid.durationSeconds.round()));
      expect(t.lucid.nextMs, at(300));
      // Without a jump the bonus is left alone.
      final fine = base.copyWith(
        lucid: LucidState(nextMs: at(300), endMs: at(30)),
      );
      expect(
        identical(
          LucidMoments.tick(fine, now, const FixedRandomSource(0)),
          fine,
        ),
        isTrue,
      );
    });
  });

  group('rare dreams', () {
    final base = gameWithLooms(level: 10, helpers: true);

    test('the meter fills with loom time and drops a dream', () {
      var s = RareDreams.tick(base, const FixedRandomSource(0.5));
      expect(s.rareNextAt, Collections.meterFirst);
      expect(
        identical(RareDreams.tick(s, const FixedRandomSource(0.5)), s),
        isTrue,
      );
      expect(identical(RareDreams.addMeter(s, -1), s), isTrue);
      expect(identical(RareDreams.addMeter(s, double.nan), s), isTrue);
      s = RareDreams.addMeter(s, Collections.meterFirst + 10);
      final d = RareDreams.tick(s, _Seq([0.1, 0.0, 0.5]));
      expect(d.collection, {Collections.allDreams.first.id});
      expect(d.stats.rareDrops, 1);
      expect(d.rareMeter, 10);
      expect(d.rareNextAt, closeTo(Collections.meterBase, 1e-6));
      expect(RareDreams.found(d), 1);
    });

    test('a duplicate turns into shards', () {
      final first = Collections.allDreams.first.id;
      final s = base.copyWith(
        collection: {first},
        rareNextAt: 10,
        rareMeter: 20,
        stats: base.stats.copyWith(rareDrops: 1),
      );
      // 0.9 >= bias: pick from all; 0.0: the first dream (a duplicate).
      final d = RareDreams.tick(s, _Seq([0.9, 0.0, 0.5]));
      expect(d.collection, {first});
      expect(d.shards, Collections.duplicateShards);
      expect(d.stats.shardsEarned, Collections.duplicateShards);
    });

    test('a long absence banks at most one extra drop', () {
      final s = base.copyWith(rareNextAt: 10, rareMeter: 1e12);
      final d = RareDreams.tick(s, const FixedRandomSource(0.5));
      expect(d.rareMeter, lessThanOrEqualTo(d.rareNextAt));
    });

    test('thresholds grow with each drop', () {
      final a = base.copyWith(stats: base.stats.copyWith(rareDrops: 1));
      final b = base.copyWith(stats: base.stats.copyWith(rareDrops: 11));
      expect(
        RareDreams.meanThreshold(b),
        greaterThan(RareDreams.meanThreshold(a)),
      );
    });

    test('sets: found counts and completion', () {
      final set = Collections.sets[2];
      final s = base.copyWith(collection: {set.dreams[0].id, set.dreams[1].id});
      expect(RareDreams.foundIn(s, set), 2);
      expect(RareDreams.setComplete(s, set), isFalse);
      final all = base.copyWith(collection: {for (final d in set.dreams) d.id});
      expect(RareDreams.setComplete(all, set), isTrue);
    });

    test('collection data: 54 dreams in 9 sets of 6, unique ids', () {
      expect(Collections.sets.length, 9);
      expect(Collections.earlyDreams.length, 36);
      expect(Collections.allDreams.length, 54);
      expect(Collections.allDreams.map((d) => d.id).toSet().length, 54);
      for (final set in Collections.sets) {
        expect(set.dreams.length, 6);
        expect(set.bonusText, isNotEmpty);
      }
    });

    test('ticking play advances the meter by loom-seconds', () {
      final s = base.copyWith(rareNextAt: 1e9);
      final t = Engine.tick(s, 2, t0, const FixedRandomSource(0.5));
      expect(t.rareMeter, closeTo(2.0 * 8, 1e-9));
    });
  });

  group('dream jar', () {
    final base = gameWithLooms(level: 5);

    test('fills from play points up to the capacity', () {
      var s = DreamJarRules.addPoints(base, DreamJar.pointsPerStar * 3 + 5);
      expect(s.jarStars, 3);
      expect(s.jarPoints, 5);
      expect(identical(DreamJarRules.addPoints(s, 0), s), isTrue);
      s = DreamJarRules.addPoints(s, 1 << 40);
      expect(s.jarStars, DreamJar.capacity);
      expect(DreamJarRules.isFull(s), isTrue);
      expect(identical(DreamJarRules.addPoints(s, 10), s), isTrue);
    });

    test('opens only when it is full', () {
      expect(
        Engine.canOpenDreamJar(base.copyWith(jarStars: DreamJar.capacity - 1)),
        isFalse,
      );
      expect(
        Engine.canOpenDreamJar(base.copyWith(jarStars: DreamJar.capacity)),
        isTrue,
      );
      expect(Engine.dreamJarCapacity(base), DreamJar.capacity);
    });

    test('buying it grants its stars and a rare card, once per token', () {
      final s = base.copyWith(jarStars: 40, jarPoints: 7, stars: 5);
      final g = Engine.grantPurchase(s, DreamJar.productId, 'tok1', t0);
      expect(g.stars, 45);
      expect(g.jarStars, 0);
      expect(g.jarPoints, 0);
      expect(g.stats.jarsOpened, 1);
      expect(g.cards.values.single.rarity, Rarity.rare.index);
      expect(
        identical(Engine.grantPurchase(g, DreamJar.productId, 'tok1', t0), g),
        isTrue,
      );
      expect(Engine.allProducts, contains(DreamJar.productId));
      expect(Balance.consumableProducts, contains('dream_jar'));
    });

    test('manual payouts and nightmares add points', () {
      final s = gameWithOneLoom(0, level: 1).copyWith(nightmareLeft: 5);
      final n = Engine.tapNightmare(s, t0);
      expect(
        n.state.jarStars * DreamJar.pointsPerStar + n.state.jarPoints,
        DreamJar.pointsPerNightmare,
      );
    });
  });
}
