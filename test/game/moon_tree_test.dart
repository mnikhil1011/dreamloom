import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

GameState _with(Set<String> skills, {GameState? base}) =>
    (base ?? gameWithLooms(level: 10, helpers: true)).copyWith(skills: skills);

void main() {
  group('tree data', () {
    test('30 to 40 nodes in 5 branches, unique ids', () {
      expect(MoonTree.nodes.length, inInclusiveRange(30, 40));
      expect(MoonTree.byId.length, MoonTree.nodes.length);
      expect(
        MoonTree.nodes.map((n) => n.branch).toSet(),
        SkillBranch.values.toSet(),
      );
    });

    test('prerequisites exist, come from lower tiers, no cycles', () {
      for (final n in MoonTree.nodes) {
        for (final r in n.requires) {
          final req = MoonTree.byId[r];
          expect(req, isNotNull, reason: '${n.id} needs $r');
          expect(req!.tier, lessThan(n.tier), reason: '${n.id} needs $r');
        }
        expect(n.description, isNotEmpty);
        expect(n.tier, inInclusiveRange(1, 7));
      }
    });

    test('costs rise with each tier', () {
      for (var i = 1; i < MoonTree.tierCosts.length; i++) {
        expect(MoonTree.tierCosts[i], greaterThan(MoonTree.tierCosts[i - 1]));
      }
      expect(MoonTree.byId['inc_warm']!.cost, MoonTree.tierCosts.first);
    });
  });

  group('buying', () {
    final open = freshGame().copyWith(dawnCount: 1, shards: 10000);

    test('buys a root node and spends shards', () {
      final s = Engine.buySkill(open, 'inc_warm');
      expect(s.skills, {'inc_warm'});
      expect(s.shards, 10000 - MoonTree.byId['inc_warm']!.cost);
      expect(SkillRules.owned(s, 'inc_warm'), isTrue);
    });

    test('refusals return the same state', () {
      // Tree closed before the first Dawn.
      final closed = open.copyWith(dawnCount: 0);
      expect(SkillRules.treeOpen(closed), isFalse);
      expect(identical(Engine.buySkill(closed, 'inc_warm'), closed), isTrue);
      // Prerequisite missing.
      expect(Engine.canBuySkill(open, 'inc_village'), isFalse);
      expect(identical(Engine.buySkill(open, 'inc_village'), open), isTrue);
      // Not enough shards.
      final poor = open.copyWith(shards: 1);
      expect(identical(Engine.buySkill(poor, 'inc_warm'), poor), isTrue);
      // Already owned, unknown id.
      final owned = Engine.buySkill(open, 'inc_warm');
      expect(identical(Engine.buySkill(owned, 'inc_warm'), owned), isTrue);
      expect(identical(Engine.buySkill(open, 'nope'), open), isTrue);
      expect(SkillRules.reachable(open, 'nope'), isFalse);
    });

    test('a node with two prerequisites needs both', () {
      final s = open.copyWith(
        skills: {'inc_warm', 'inc_village', 'inc_harbour', 'inc_isles'}
          ..addAll({'inc_golden', 'inc_polish'}),
      );
      expect(Engine.canBuySkill(s, 'inc_starlit'), isFalse);
      final both = s.copyWith(skills: {...s.skills, 'dawn_chorus'});
      expect(Engine.canBuySkill(both, 'inc_starlit'), isTrue);
    });

    test('available lists reachable nodes, cheapest first', () {
      final list = SkillRules.available(open);
      expect(list.map((n) => n.tier).toSet(), {1});
      expect(list.length, 5);
      final total = MoonTree.nodes.fold<int>(0, (a, n) => a + n.cost);
      expect(SkillRules.shardsToComplete(open), total);
      final all = open.copyWith(skills: MoonTree.byId.keys.toSet());
      expect(SkillRules.available(all), isEmpty);
      expect(SkillRules.shardsToComplete(all), 0);
    });
  });

  group('every perk does what it says', () {
    final base = gameWithLooms(level: 10, helpers: true);

    test('income perks', () {
      final g0 = Economy.globalMultiplier(base, boosted: false);
      expect(
        Economy.globalMultiplier(_with({'inc_warm'}), boosted: false),
        closeTo(g0 * 1.25, 1e-9),
      );
      expect(
        Economy.globalMultiplier(_with({'inc_village'}), boosted: false),
        closeTo(g0 * 1.5, 1e-9),
      );
      // Harbour lights only work in Harbour.
      final harbourLights = _with({'inc_harbour'});
      expect(
        Economy.globalMultiplier(harbourLights, boosted: false),
        closeTo(g0, 1e-9),
      );
      expect(
        Economy.globalMultiplier(
          harbourLights.copyWith(town: 1),
          boosted: false,
        ),
        closeTo(g0 * 1.5, 1e-9),
      );
      expect(
        Economy.globalMultiplier(
          _with({'inc_golden', 'inc_starlit'}),
          boosted: false,
        ),
        closeTo(g0 * 6, 1e-9),
      );
    });

    test('Moonstone polish: 12% per moonstone', () {
      final s = _with({'inc_polish'}).copyWith(moonstones: 10);
      expect(Economy.moonstoneBonus(s), closeTo(0.12, 1e-12));
      expect(Economy.globalMultiplier(s, boosted: false), closeTo(2.2, 1e-9));
    });

    test('Nimble fingers doubles hand-spun payouts only', () {
      final manual = gameWithLooms(level: 10);
      final p = Economy.payoutPerCycle(manual, 0, boosted: false);
      final fingers = manual.copyWith(skills: {'luc_fingers'});
      expect(
        Economy.payoutPerCycle(fingers, 0, boosted: false),
        closeTo(p * 2, 1e-9),
      );
      final helped = _with({'luc_fingers'});
      expect(
        Economy.payoutPerCycle(helped, 0, boosted: false),
        closeTo(Economy.payoutPerCycle(base, 0, boosted: false), 1e-9),
      );
    });

    test('offline perks', () {
      final cap = Economy.offlineCapSeconds(base);
      expect(Economy.offlineCapSeconds(_with({'auto_shift'})), cap + 7200);
      expect(Economy.offlineCapSeconds(_with({'auto_owl'})), cap + 6 * 3600);
      final away = base.copyWith(lastSeenMs: ms(t0) - 3600000);
      final ledger = away.copyWith(skills: {'auto_ledger'});
      expect(
        Engine.computeOffline(ledger, t0).earned,
        closeTo(Engine.computeOffline(away, t0).earned * 1.5, 1e-6),
      );
    });

    test('Early hands halves helper costs', () {
      final s = _with({'auto_hands'});
      expect(Economy.helperCostFor(s, 3), Balance.looms[3].helperCost / 2);
    });

    test('Head start and Morning crew set up the next night', () {
      final ready = freshGame().copyWith(
        totalEarned: Balance.moonstoneDivisor * 400,
        skills: {'auto_head', 'auto_crew'},
      );
      final after = Engine.dawn(ready, t0);
      expect(after.looms.take(3).map((l) => l.level), [10, 10, 10]);
      expect(after.looms[3].level, 0);
      expect(after.looms.take(3).every((l) => l.hasHelper), isTrue);
      expect(after.looms.skip(3).any((l) => l.hasHelper), isFalse);
      final crewOnly = Engine.dawn(ready.copyWith(skills: {'auto_crew'}), t0);
      expect(crewOnly.looms[0].hasHelper, isTrue);
      expect(crewOnly.looms[1].hasHelper, isFalse); // loom 1 not owned
    });

    test('Morning light starts the night boosted', () {
      final ready = freshGame().copyWith(
        totalEarned: Balance.moonstoneDivisor * 400,
        skills: {'dawn_light'},
      );
      final after = Engine.dawn(ready, t0);
      expect(Engine.boostRemaining(after, t0), const Duration(minutes: 20));
    });

    test('Tidy workshop buys the cheapest level every 10 s', () {
      final s = gameWithLooms(
        level: 5,
        dreamlight: 1e9,
      ).copyWith(skills: {'auto_tidy'});
      final rng = const FixedRandomSource(0.5);
      var g = Engine.tick(s, 0.1, t0, rng);
      expect(g.stats.autoBuys, 1);
      expect(g.looms[0].level, 6); // loom 0 is cheapest
      expect(g.stats.levelsBought, 1);
      g = Engine.tick(g, 5, t0, rng);
      expect(g.stats.autoBuys, 1);
      g = Engine.tick(g, 5, t0, rng);
      expect(g.stats.autoBuys, 2);
      // Nothing affordable: the timer still runs, nothing is bought.
      final broke = s.copyWith(dreamlight: 0);
      final b = Engine.tick(broke, 0.1, t0, rng);
      expect(b.stats.autoBuys, 0);
      expect(b.autoBuyTimer, closeTo(10, 0.2));
    });

    test('lucid perks', () {
      final s = _with({'luc_eyes', 'luc_long', 'luc_echo'});
      expect(
        LucidMoments.minGapSeconds(s),
        closeTo(Lucid.minSeconds * 0.7, 1e-9),
      );
      expect(LucidMoments.durationSeconds(s), Lucid.durationSeconds + 30);
      expect(LucidMoments.multiplierValue(s), 10);
    });

    test('nightmare perks', () {
      final s = _with({'luc_net'}).copyWith(nightmareLeft: 5);
      final plain = base.copyWith(nightmareLeft: 5);
      expect(
        Engine.tapNightmare(s, t0).reward,
        closeTo(Engine.tapNightmare(plain, t0).reward * 2, 1e-6),
      );
      final restless = _with({'luc_restless'}).copyWith(nightmareTimer: 0.05);
      final t = Engine.tick(restless, 0.1, t0, const FixedRandomSource(0));
      expect(
        t.nightmareTimer,
        closeTo(Balance.nightmareMinSeconds * 0.7, 1e-9),
      );
    });

    test('jar, boost, card and commission perks', () {
      expect(
        Engine.dreamJarCapacity(_with({'luc_jar'})),
        DreamJar.capacity + 30,
      );
      expect(Engine.boostHoursFor(_with({'luc_slumber'}), 4), 6);
      expect(Engine.boostHoursFor(base, 4), 4);
      expect(
        HelperCards.levelBonus(_with({'help_words'})),
        closeTo(0.2, 1e-12),
      );
      expect(
        HelperCards.maxLevel(
          _with({'help_lore'}),
          const CardState(rarity: 0, level: 1),
        ),
        Cards.maxLevel[0] + 5,
      );
      expect(CommissionRules.slots(_with({'help_desk', 'help_desk2'})), 3);
      expect(
        Perks.value(_with({'help_patron'}), PerkEffect.commissionRewardMult),
        1.5,
      );
      expect(Perks.value(_with({'help_sense'}), PerkEffect.cardDropAdd), 1);
    });

    test('Dawn perks', () {
      final ready = freshGame().copyWith(
        totalEarned: Balance.moonstoneDivisor * 100,
      );
      expect(Economy.dawnGain(ready), 10);
      final chorus = ready.copyWith(skills: {'dawn_chorus'});
      expect(Economy.dawnGain(chorus), 12); // sqrt(150) = 12.2
      final later = t0.add(const Duration(minutes: 60));
      final plain = Engine.shardsForDawn(ready, later);
      final song = Engine.shardsForDawn(
        ready.copyWith(skills: {'dawn_song'}),
        later,
      );
      expect(song, (plain / 1.0 * 1.5).floor());
    });

    test('Collector\'s eye shortens the wait for rare dreams', () {
      final s = _with({'help_eye'});
      expect(
        RareDreams.meanThreshold(s),
        closeTo(RareDreams.meanThreshold(base) / 1.5, 1e-9),
      );
    });

    test('a completed rare-dream set works like a perk', () {
      final cosy = Collections.sets.first;
      final s = base.copyWith(collection: {for (final d in cosy.dreams) d.id});
      expect(Perks.completedSets(s), [cosy]);
      expect(
        Economy.globalMultiplier(s, boosted: false),
        closeTo(Economy.globalMultiplier(base, boosted: false) * 1.25, 1e-9),
      );
      expect(Perks.active(s), [cosy.bonus]);
      // One short of the set: nothing.
      final almost = base.copyWith(
        collection: {for (final d in cosy.dreams.skip(1)) d.id},
      );
      expect(Perks.completedSets(almost), isEmpty);
    });

    test('perk values are cached but follow state changes', () {
      final a = _with({'inc_warm'});
      expect(Perks.value(a, PerkEffect.incomeMult), 1.25);
      final b = a.copyWith(skills: {...a.skills, 'inc_golden'});
      expect(Perks.value(b, PerkEffect.incomeMult), 2.5);
      expect(Perks.value(a, PerkEffect.incomeMult), 1.25);
      expect(Perks.isMultiplier(PerkEffect.jarCapAdd), isFalse);
      expect(Perks.value(base, PerkEffect.jarCapAdd), 0);
      expect(Perks.autoBuySeconds(base), isNull);
      expect(Perks.startLevels(base), (looms: 0, level: 0));
      // Unknown node ids in a save are ignored.
      expect(Perks.active(_with({'ghost_node'})), isEmpty);
    });
  });
}
