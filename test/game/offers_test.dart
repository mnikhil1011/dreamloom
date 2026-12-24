import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/garden_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/game/model/offers_state.dart';
import 'package:dreamloom/game/model/sea_state.dart';
import 'package:flutter_test/flutter_test.dart';

final t0 = DateTime(2027, 3, 10, 12);

GameState settled({double play = 3600}) {
  final g = Engine.skipTutorial(
    GameState.initial(t0.millisecondsSinceEpoch),
    t0,
  );
  return g.copyWith(stats: g.stats.copyWith(playSeconds: play));
}

/// Plays on until a visitor stands in the town.
(GameState, double) untilVisitor(GameState s) {
  var g = OfferRules.tick(s, t0);
  final from = g.stats.playSeconds;
  while (g.offers.open.isEmpty && g.stats.playSeconds < from + 7200) {
    g = OfferRules.tick(
      g.copyWith(
        stats: g.stats.copyWith(playSeconds: g.stats.playSeconds + 10),
      ),
      t0,
    );
  }
  return (g, g.stats.playSeconds - from);
}

void main() {
  group('limits', () {
    test('nothing at all in the first half hour or the tutorial', () {
      final early = settled(play: Offers.quietSeconds - 1);
      for (final k in Offers.perDay.keys) {
        expect(OfferRules.left(early, t0, k), 0, reason: k.name);
        expect(OfferRules.left(settled(), t0, k), greaterThan(0));
      }
      expect(OfferRules.afterDawn(early, 100, t0).offers.open, isEmpty);
      expect(OfferRules.settled(settled().copyWith(tutorialStep: 2)), isFalse);
    });

    test('twenty a day together, then they hide until tomorrow', () {
      final g = settled().copyWith(
        offers: OffersState(
          day: 1 << 30,
          total: Offers.dailyCeiling,
          used: const {},
        ),
      );
      for (final k in Offers.perDay.keys) {
        expect(OfferRules.left(g, t0, k), 0, reason: k.name);
      }
    });

    test('a new day refills them, a clock set back does not', () {
      var g = OfferRules.afterChest(
        settled(),
        const ChestStatus(available: true, day: 1),
        t0,
      );
      g = OfferRules.take(g, g.offers.open.single, t0);
      expect(OfferRules.left(g, t0, AdPlacement.dailyChest), 0);
      final back = t0.subtract(const Duration(days: 2));
      expect(OfferRules.left(g, back, AdPlacement.dailyChest), 0);
      final next = t0.add(const Duration(days: 1));
      expect(OfferRules.left(g, next, AdPlacement.dailyChest), 1);
    });
  });

  group('the Dawn blessing', () {
    test('is a tenth of the moonstones, at least one', () {
      for (final (gain, want) in [(1, 1.0), (9, 1.0), (40, 4.0), (250, 25.0)]) {
        final o = OfferRules.afterDawn(settled(), gain, t0).offers.open.single;
        expect(o.gift, {'moonstones': want});
      }
    });

    test('comes on top: the next Dawn pays as much as without it', () {
      GameState night(GameState g, double total) =>
          g.copyWith(totalEarned: total, runEarned: total);
      final first = Engine.dawn(night(settled(), 1e13), t0);
      final blessed = OfferRules.take(first, first.offers.open.single, t0);
      final extra = blessed.moonstones - first.moonstones;
      expect(extra, greaterThan(0));
      final next = t0.add(const Duration(days: 1));
      expect(
        Engine.dawn(night(blessed, 5e13), next).moonstones,
        Engine.dawn(night(first, 5e13), next).moonstones + extra,
      );
      // And it is still so after the game was closed.
      final again = GameState.fromJson(blessed.toJson());
      expect(
        Economy.dawnGain(night(again, 5e13)),
        Economy.dawnGain(night(first, 5e13)),
      );
    });

    test('is paid once, and still after its strip ran out', () {
      final g = OfferRules.afterDawn(settled(), 40, t0);
      final o = g.offers.open.single;
      final later = t0.add(const Duration(hours: 1));
      final ticked = OfferRules.tick(g, later);
      expect(ticked.offers.open, isEmpty);
      expect(OfferRules.showing(g, null, later), isNull);
      expect(OfferRules.take(ticked, o, later).moonstones, g.moonstones + 4);
    });
  });

  test('today’s chest twice gives the same stars and cards', () {
    // The helper already has a card, so every new one counts as a copy.
    final before = OfferRules.give(settled(), const {'cards': 1}, t0);
    final once = Engine.claimChest(before, t0);
    final o = once.offers.open.single;
    expect(o.kind, AdPlacement.dailyChest);
    final twice = OfferRules.take(once, o, t0);
    expect(twice.stars - once.stars, once.stars - before.stars);
    int cards(GameState g) => g.cards.values.fold(0, (n, c) => n + c.copies);
    expect(cards(twice) - cards(once), cards(once) - cards(before));
  });

  group('the dream visitor', () {
    test('comes every 15 to 25 minutes of play, four a day', () {
      var (g, wait) = untilVisitor(settled());
      final gifts = <Map<String, double>>[];
      for (var i = 0; i < Offers.perDay[AdPlacement.dreamVisitor]!; i++) {
        expect(wait, inInclusiveRange(14.9 * 60, 25.2 * 60));
        final o = OfferRules.showing(g, null, t0)!;
        expect(o.kind, AdPlacement.dreamVisitor);
        gifts.add(o.gift);
        g = OfferRules.take(g, o, t0);
        (g, wait) = untilVisitor(g);
      }
      expect(OfferRules.showing(g, null, t0), isNull);
      expect(gifts.toSet().length, greaterThanOrEqualTo(3));
    });

    test('leaves after a minute, and Not now costs nothing', () {
      final (g, _) = untilVisitor(settled());
      final o = g.offers.open.single;
      final gone = OfferRules.tick(g, t0.add(const Duration(seconds: 61)));
      expect(gone.offers.open, isEmpty);
      final no = OfferRules.decline(g, o, t0);
      expect(no.offers.open, isEmpty);
      expect(no.stars, g.stars);
      expect(OfferRules.left(no, t0, AdPlacement.dreamVisitor), 4);
    });
  });

  group('the islands', () {
    GameState there(IslandsState i) => settled().copyWith(
      islands: i.copyWith(boatRepaired: true, visited: IslandId.values.toSet()),
    );

    test('a speed-up takes 30 minutes off a trip, three a day each', () {
      final ms = t0.millisecondsSinceEpoch;
      var g = there(
        IslandsState(
          sea: SeaState(
            lastMs: ms,
            trips: [
              CrewTrip(startMs: ms, minutes: 240, layer: 0),
              null,
              null,
              null,
            ],
          ),
        ),
      );
      final end = g.islands.sea.trips.first!.endMs;
      for (var i = 1; i <= 3; i++) {
        expect(OfferRules.canSpeedUp(g, IslandId.sleepsea, t0), isTrue);
        g = OfferRules.speedUp(g, IslandId.sleepsea, t0);
        expect(g.islands.sea.trips.first!.endMs, end - i * 30 * 60000);
      }
      expect(OfferRules.canSpeedUp(g, IslandId.sleepsea, t0), isFalse);
      expect(
        identical(OfferRules.speedUp(g, IslandId.sleepsea, t0), g),
        isTrue,
      );
      expect(
        OfferRules.left(g, t0, AdPlacement.islandSpeed, IslandId.dunes.name),
        3,
      );
      // Nothing under way: no button.
      expect(OfferRules.canSpeedUp(g, IslandId.stargarden, t0), isFalse);
    });

    test('a harvest doubled pays exactly what it brought, once a day', () {
      final a = there(const IslandsState());
      final b = a.copyWith(
        islands: a.islands.copyWith(
          sea: a.islands.sea.copyWith(pearls: const [2, 0, 3, 0, 0, 0]),
        ),
      );
      var g = OfferRules.afterHarvest(a, b, IslandId.sleepsea, t0);
      final o = OfferRules.showing(g, IslandId.sleepsea, t0)!;
      expect(OfferRules.showing(g, null, t0), isNull);
      g = OfferRules.take(g, o, t0);
      expect(g.islands.sea.pearls, [4, 0, 6, 0, 0, 0]);
      expect(
        OfferRules.afterHarvest(a, b, IslandId.sleepsea, t0).offers.open,
        hasLength(1),
      );
      expect(
        OfferRules.afterHarvest(
          g,
          g.copyWith(
            islands: g.islands.copyWith(
              sea: g.islands.sea.copyWith(pearls: const [9, 9, 9, 0, 0, 0]),
            ),
          ),
          IslandId.sleepsea,
          t0,
        ).offers.open,
        isEmpty,
      );
    });

    test('Not now on a harvest is not asked again that day', () {
      final a = there(const IslandsState());
      final b = a.copyWith(
        islands: a.islands.copyWith(
          garden: const GardenState(harvests: 5, lifetimeDust: 50, dust: 50),
        ),
      );
      final g = OfferRules.afterHarvest(a, b, IslandId.stargarden, t0);
      final no = OfferRules.decline(g, g.offers.open.single, t0);
      expect(
        OfferRules.left(
          no,
          t0,
          AdPlacement.islandHarvest,
          IslandId.stargarden.name,
        ),
        0,
      );
      expect(no.offers.total, 0);
    });

    test('a small harvest is not worth a question', () {
      final a = there(const IslandsState());
      final b = a.copyWith(
        islands: a.islands.copyWith(
          sea: a.islands.sea.copyWith(pearls: const [2, 0, 0, 0, 0, 0]),
        ),
      );
      expect(
        OfferRules.afterHarvest(a, b, IslandId.sleepsea, t0).offers.open,
        isEmpty,
      );
    });
  });

  test('the save keeps counts and an open offer, and drops nonsense', () {
    final g = OfferRules.afterDawn(settled(), 40, t0);
    final back = GameState.fromJson(g.toJson());
    expect(back.offers.toJson(), g.offers.toJson());
    final odd = OffersState.fromJson({
      'day': 'x',
      'used': {'a': -4},
      'total': 900,
      'open': [
        {
          'kind': 'nope',
          'gift': {'stars': 5},
        },
        {
          'kind': 'dreamVisitor',
          'gift': {'stars': 'many'},
        },
        7,
      ],
    });
    expect(odd.open, isEmpty);
    expect(odd.total, Offers.dailyCeiling);
    expect(odd.used['a'], 0);
  });
}
