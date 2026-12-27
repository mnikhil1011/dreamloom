// 1.9 round 3: plots with a choice, the new buildings, and what the
// Upgrades menu lists.
import 'dart:convert';

import 'package:dreamloom/config/choices.dart';
import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2026, 6, 1, 20);

GameState town(int level, {Map<String, int> places = const {}, int gems = 0}) {
  var g =
      Engine.skipTutorial(
        GameState.initial(now.millisecondsSinceEpoch),
        now,
      ).copyWith(
        dreamlight: 1e15,
        stars: gems,
        growth: GrowthState(town: level + 0.0, built: 9),
      );
  for (final e in places.entries) {
    g = g.copyWith(
      venues: g.venues.withVenue(e.key, VenueState(level: e.value)),
    );
  }
  return g;
}

GameState roundTrip(GameState g) => GameState.fromJson(
  jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>,
);

GameState picked(GameState g, String id, String pick) =>
    g.copyWith(growth: g.growth.copyWith(picks: {...g.growth.picks, id: pick}));

void main() {
  group('a plot with a choice', () {
    test('every choice is whole: a name, a line, its own way', () {
      final plots = [
        Choices.works,
        for (final v in Venues.all)
          if (v.choices.isNotEmpty) Roster.venueId(v.id),
      ];
      expect(plots, hasLength(5));
      for (final id in plots) {
        final all = Choices.of(id);
        expect(all.length, inInclusiveRange(2, 3), reason: id);
        expect(all.first.way, PlayWay.wakeful, reason: id);
        expect({for (final c in all) c.way}, hasLength(all.length));
        expect({for (final c in all) c.id}, hasLength(all.length));
        for (final c in all) {
          expect(c.name, isNotEmpty);
          expect(c.line.length, lessThan(70), reason: c.line);
        }
      }
      for (final v in Venues.all) {
        for (final c in v.choices) {
          expect((c.id, c.level, c.tab), (v.id, v.level, v.tab));
        }
      }
    });

    test('building with a pick puts that one there', () {
      for (final c in Venues.well2.choices) {
        var g = GrowthRules.build(
          town(5),
          Roster.byId['venue_well2']!,
          now,
          pick: c.pick,
        );
        expect(g.growth.jobs.single.id, 'venue_well2');
        g = GrowthRules.tick(g, now.add(const Duration(hours: 1)));
        expect(VenueRules.face(g, Venues.well2), c);
      }
    });

    test('a pick that is not one leaves the first', () {
      final g = GrowthRules.build(
        town(5),
        Roster.byId['venue_well2']!,
        now,
        pick: 'nonsense',
      );
      expect(g.growth.picks, isEmpty);
      expect(VenueRules.face(g, Venues.well2).pick, 'sky');
      expect(
        VenueRules.face(picked(g, 'venue_well2', 'x'), Venues.well2).pick,
        'sky',
      );
    });

    test('a town from before has the puppets, and no show is lost', () {
      final g = town(10, places: {'theater': 6});
      expect(VenueRules.face(g, Venues.theater).pick, 'puppet');
      final on = g.copyWith(
        venues: g.venues.withVenue(
          'theater',
          VenueState(
            level: 6,
            show: 2,
            startMs: now.millisecondsSinceEpoch - 5000,
            endMs: now.millisecondsSinceEpoch - 1,
          ),
        ),
      );
      final after = VenueRules.collect(on, Venues.theater, now);
      expect(after.dreamlight, greaterThan(on.dreamlight));
      expect(after.venues.shows, on.venues.shows + 1);
    });

    test('a show that nobody collected is paid when the plot changes', () {
      final pick = Choices.of('venue_theater').last.id;
      final base = town(12, places: {'theater': 6});
      var g = GrowthRules.swap(base, 'venue_theater', pick, now);
      expect(g.growth.jobs, hasLength(1));
      g = VenueRules.start(g, Venues.theater, 0, now);
      expect(g.venues.venue('theater').playing, isTrue);
      final before = g.dreamlight;
      g = GrowthRules.tick(g, now.add(const Duration(hours: 9)));
      expect(VenueRules.face(g, Venues.theater).pick, pick);
      expect(g.dreamlight, greaterThan(before));
      expect(g.venues.shows, base.venues.shows + 1);
      expect(g.venues.venue('theater').playing, isFalse);
    });

    test(
      'a rebuild keeps the level, works on meanwhile, one a day is free',
      () {
        var g = town(12, places: {'well2': 7}, gems: 100);
        g = GrowthRules.swap(g, 'venue_well2', 'water', now);
        expect(g.stars, 100);
        expect(g.growth.jobs.single.kind, BuildKind.swap);
        expect(VenueRules.face(g, Venues.well2).pick, 'sky');
        expect(VenueRules.ready(g, Venues.well2, now), isTrue);
        // Saved half-way, it goes on.
        g = roundTrip(g);
        final later = now.add(const Duration(minutes: 5));
        g = GrowthRules.tick(g, later);
        expect(VenueRules.face(g, Venues.well2).pick, 'water');
        expect(g.venues.venue('well2').level, 7);
        expect(g.growth.built, 9, reason: 'no new building');
        // The second one today costs gems, tomorrow it is free again.
        expect(GrowthRules.swapGems(g, later), Choices.rebuildGems);
        final paid = GrowthRules.swap(g, 'venue_well2', 'mist', later);
        expect(paid.stars, 100 - Choices.rebuildGems);
        expect(GrowthRules.swapGems(g, now.add(const Duration(days: 1))), 0);
      },
    );

    test('no rebuild without gems, a builder, or into the same', () {
      final g = town(12, places: {'well2': 1});
      expect(GrowthRules.canSwap(g, 'venue_well2', 'sky', now), isFalse);
      expect(GrowthRules.canSwap(g, 'venue_well2', 'nope', now), isFalse);
      expect(GrowthRules.canSwap(g, 'venue_post2', 'cards', now), isFalse);
      final once = GrowthRules.tick(
        GrowthRules.swap(g, 'venue_well2', 'water', now),
        now.add(const Duration(minutes: 5)),
      );
      expect(GrowthRules.swap(once, 'venue_well2', 'sky', now), same(once));
      final busy = GrowthRules.build(
        GrowthRules.build(g, Roster.byId['loom_1']!, now),
        Roster.byId['loom_2']!,
        now,
      );
      expect(GrowthRules.freeBuilders(busy), 0);
      expect(GrowthRules.canSwap(busy, 'venue_well2', 'water', now), isFalse);
    });

    test('"suits you" goes by how one plays', () {
      GameState player({double minutes = 60, int taps = 0, int rare = 0}) {
        final g = town(12);
        return g.copyWith(
          venues: g.venues.copyWith(cheers: taps),
          stats: g.stats.copyWith(playSeconds: minutes * 60, rareDrops: rare),
        );
      }

      PlayWay way(GameState g) => GrowthRules.suits(g, 'venue_post2')!.way;
      expect(way(player(minutes: 5)), PlayWay.wakeful, reason: 'just began');
      expect(way(player(taps: 400)), PlayWay.wakeful);
      expect(way(player(taps: 10)), PlayWay.steady);
      expect(way(player(rare: 20)), PlayWay.curious);
      // No curious dye: the calm one.
      expect(
        GrowthRules.suits(player(rare: 20), 'venue_dyes')!.way,
        PlayWay.steady,
      );
      expect(GrowthRules.suits(player(), 'venue_inn'), isNull);
    });

    test('no light choice is a trap for the player it suits', () {
      // Light a second, as a share of the town's income: the watcher takes
      // two of three as they come, the calm one looks in now and then.
      double worth(VenueDef d, int level) {
        final g = picked(
          town(25, places: {d.id: level, 'theater': 1, 'fountain': 1}),
          Roster.venueId(d.id),
          d.pick,
        );
        final more = 1 + Venues.levelBonus * (level - 1);
        return switch (d.kind) {
          VenueKind.wish => d.pays * more / d.everySeconds * 2 / 3,
          VenueKind.guests => d.pays * more / d.everySeconds,
          _ => VenueRules.share(g, d) - 1,
        };
      }

      for (final v in [Venues.well2, Venues.post2, Venues.dyes]) {
        for (final level in [1, 10, 30]) {
          final all = [
            for (final c in v.choices)
              if (c.kind != VenueKind.shards) worth(c, level),
          ]..sort();
          expect(
            all.last / all.first,
            lessThan(2.7),
            reason: '${v.id} $level $all',
          );
        }
      }
    });

    test('the shadow troupe brings a rare dream sooner', () {
      GameState seen(String troupe) {
        final g = picked(
          town(10, places: {'theater': 6}),
          'venue_theater',
          troupe,
        );
        final on = VenueRules.start(g, Venues.theater, 2, now);
        return VenueRules.collect(
          on,
          Venues.theater,
          now.add(const Duration(hours: 2)),
        );
      }

      expect(seen('shadow').rareMeter, greaterThan(seen('opera').rareMeter));
      expect(seen('opera').dreamlight, greaterThan(0));
    });

    test('the machine picked for the Loomworks works harder', () {
      final g = town(12);
      final open = GrowthRules.raise(g, 'works');
      for (final m in Machine.values) {
        final with_ = picked(open, Choices.works, m.name);
        for (final other in Machine.values) {
          expect(
            Pipeline.machineLevel(with_, other),
            other == m ? Choices.machineLevels : 0,
          );
        }
        // Not before the Loomworks stand.
        expect(Pipeline.machineLevel(picked(g, Choices.works, m.name), m), 0);
      }
    });
  });

  group('the new buildings', () {
    test('homes, water, dyes and the mill lift the whole town', () {
      final none = Economy.globalMultiplier(town(25), boosted: false);
      for (final d in [Venues.hammocks, Venues.houses, Venues.mill]) {
        final one = town(25, places: {d.id: 1});
        expect(
          Economy.globalMultiplier(one, boosted: false) / none,
          closeTo(1 + d.share, 1e-9),
        );
        expect(VenueRules.percent(one, d), closeTo(d.share * 100, 1e-6));
      }
    });

    test('the Voice Booth is better with every Fun building', () {
      double booth(Map<String, int> fun) => VenueRules.share(
        picked(town(30, places: {'post2': 5, ...fun}), 'venue_post2', 'voice'),
        Venues.post2,
      );
      expect(booth({'fountain': 1}), greaterThan(booth({})));
      expect(
        booth({'fountain': 1, 'bandstand': 1}),
        greaterThan(booth({'fountain': 1})),
      );
    });

    test("the Builders' Lodge: everything is built sooner, up to a point", () {
      double seconds(int lodge) => GrowthRules.buildSeconds(
        town(20, places: {'lodge': lodge}),
        Roster.byId['venue_mill']!,
      );
      expect(seconds(10), closeTo(seconds(0) * 0.9, 1e-6));
      expect(seconds(30), closeTo(seconds(0) * Venues.quickestBuild, 1e-6));
      expect(seconds(90), seconds(30));
    });

    test('planes fly, and come back with light', () {
      final g = town(14, places: {'planes': 1});
      final on = VenueRules.start(g, Venues.planes, 0, now);
      expect(on.venues.venue('planes').playing, isTrue);
      expect(VenueRules.ready(on, Venues.planes, now), isFalse);
      final back = VenueRules.collect(
        on,
        Venues.planes,
        now.add(const Duration(seconds: 46)),
      );
      expect(back.dreamlight, greaterThan(on.dreamlight));
    });

    test('the net fills while away, up to eight', () {
      var g = town(20, places: {'net': 1});
      g = VenueRules.collect(g, Venues.net, now);
      int after(Duration d) => VenueRules.guests(g, Venues.net, now.add(d));
      expect(after(const Duration(minutes: 10)), 0);
      expect(after(const Duration(minutes: 90)), 3);
      expect(after(const Duration(hours: 20)), Venues.rooms);
    });
  });

  group('saving', () {
    test('picks, the day of the free rebuild and a rebuild under way', () {
      final g = GrowthRules.swap(
        picked(town(12, places: {'post2': 2}), 'venue_post2', 'voice'),
        'venue_post2',
        'letters',
        now,
      );
      final back = roundTrip(g);
      expect(back.growth.picks, g.growth.picks);
      expect(back.growth.swapDay, g.growth.swapDay);
      expect(back.growth.jobs, g.growth.jobs);
    });

    test('nonsense in a save is dropped', () {
      final g = GrowthState.fromJson({
        'town': 5,
        'picks': {'venue_well2': 7, 3: 'x', 'venue_post2': 'voice'},
        'swapDay': 'soon',
        'jobs': [
          {'id': 'venue_well2', 'kind': 'dance', 'to': 9},
        ],
      });
      expect(g.picks, {'venue_post2': 'voice'});
      expect(g.swapDay, -1);
      expect(g.jobs.single.kind, BuildKind.build);
      expect(g.jobs.single.to, '');
    });
  });

  group('the Upgrades list', () {
    GameState grownTown() {
      var g = town(20).copyWith(dreamlight: 1e15);
      for (final b in Roster.all.where((b) => b.level <= 20)) {
        g = GrowthRules.raise(g, b.id);
      }
      return g;
    }

    test('every building that can be bettered is in one kind', () {
      final g = grownTown();
      final all = [
        for (final t in BuildGroup.values) ...Upgrades.buildings(g, t),
      ];
      expect(all.toSet(), hasLength(all.length));
      expect(all, containsAll(['well', 'post', 'loom_0', 'works', 'lantern']));
      for (final v in Venues.all.where((v) => v.level <= 20)) {
        expect(all, contains(Roster.venueId(v.id)));
      }
      for (final id in all) {
        expect(Upgrades.of(g, id, now), isNotEmpty, reason: id);
      }
    });

    test('each shows more after than before', () {
      final g = grownTown();
      for (final t in BuildGroup.values) {
        for (final id in Upgrades.buildings(g, t)) {
          for (final u in Upgrades.of(g, id, now)) {
            if (u.unit == UpUnit.none || u.cost == null) continue;
            expect(
              u.then,
              greaterThanOrEqualTo(u.before),
              reason: '$id ${u.kind}',
            );
          }
        }
      }
    });

    test('the best three: three buildings, all to be paid if any can', () {
      final g = grownTown();
      final best = Upgrades.best(g, now);
      expect(best, hasLength(3));
      expect({for (final u in best) u.building}, hasLength(3));
      expect(best.every((u) => u.ready(g)), isTrue);
      final poor = g.copyWith(dreamlight: 0);
      expect(Upgrades.best(poor, now), isNotEmpty);
      final hand = GoalRules.bestBuy(g, now);
      if (hand != null && Upgrades.tabOf(hand).index >= 0) {
        expect(best.first.building, hand);
      }
    });
  });
}
