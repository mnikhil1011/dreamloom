import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/night_pass.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/config/packs.dart';
import 'package:dreamloom/config/surveys.dart';
import 'package:dreamloom/config/tuning.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/launch.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/launch_state.dart';
import 'package:flutter_test/flutter_test.dart';

final t0 = DateTime(2027, 6, 1, 9);
const _day = Duration(days: 1);

GameState played({double seconds = 60}) {
  // Installed yesterday: the extras begin on the second day (1.8).
  final g = Engine.skipTutorial(
    GameState.initial(t0.subtract(_day).millisecondsSinceEpoch),
    t0,
  );
  return g.copyWith(stats: g.stats.copyWith(playSeconds: seconds));
}

GameState points(GameState s, int n) => s.copyWith(
  launch: s.launch.copyWith(pass: s.launch.pass.copyWith(points: n)),
);

GameState dives(GameState s, int n) => s.copyWith(
  islands: s.islands.copyWith(sea: s.islands.sea.copyWith(dives: n)),
);

void main() {
  group('the Night Pass', () {
    test('starts after the tutorial, not before', () {
      final fresh = GameState.initial(t0.millisecondsSinceEpoch);
      expect(LaunchRules.tick(fresh, t0).launch.pass.season, 0);
      final s = LaunchRules.tick(played(), t0);
      expect(s.launch.pass.season, 1);
      expect(s.launch.pass.startMs, t0.millisecondsSinceEpoch);
      expect(identical(LaunchRules.tick(s, t0), s), isTrue);
    });

    test('waits for the second day, unless it was paid for', () {
      final first = Engine.skipTutorial(
        GameState.initial(t0.millisecondsSinceEpoch),
        t0,
      );
      expect(LaunchRules.tick(first, t0).launch.pass.season, 0);
      expect(LaunchRules.tick(first, t0.add(_day)).launch.pass.season, 1);
      final paid = first.copyWith(
        launch: first.launch.copyWith(
          pass: first.launch.pass.copyWith(bought: true),
        ),
      );
      expect(LaunchRules.tick(paid, t0).launch.pass.season, 1);
      expect(
        LaunchRules.tick(first.copyWith(dawnCount: 1), t0).launch.pass.season,
        1,
      );
    });

    test('30 free steps, every one with a reward', () {
      for (var i = 1; i <= NightPass.steps; i++) {
        expect(NightPass.gift(i).isEmpty, isFalse, reason: '$i');
      }
      expect(NightPass.gift(30).cardRarity, Rarity.epic);
    });

    test('daily missions alone finish it in 20 days of 30', () {
      expect(3 * NightPass.perDaily * 20, NightPass.points);
    });

    test('a claimed mission gives points', () {
      var s = LaunchRules.tick(played(), t0);
      s = Engine.refreshMissions(s, t0);
      final m = s.missions.daily.first;
      s = s.copyWith(
        missions: s.missions.copyWith(
          daily: [
            m.copyWith(progress: m.target),
            ...s.missions.daily.skip(1),
          ],
        ),
      );
      s = Engine.claimMission(s, weekly: false, index: 0);
      expect(s.launch.pass.points, NightPass.perDaily);
      // Twice is once.
      s = Engine.claimMission(s, weekly: false, index: 0);
      expect(s.launch.pass.points, NightPass.perDaily);
    });

    test('islands give points too, up to a day’s worth', () {
      // What was done before the pass doesn't count.
      var s = LaunchRules.tick(dives(played(), 500), t0);
      expect(s.launch.pass.points, 0);
      s = LaunchRules.tick(dives(s, 503), t0);
      expect(s.launch.pass.points, 3);
      s = LaunchRules.tick(dives(s, 900), t0);
      expect(s.launch.pass.points, NightPass.islandADay);
      s = LaunchRules.tick(dives(s, 901), t0);
      expect(s.launch.pass.points, NightPass.islandADay);
      // A clock set back gives no second helping; a new day does.
      s = LaunchRules.tick(dives(s, 902), t0.subtract(_day));
      expect(s.launch.pass.points, NightPass.islandADay);
      s = LaunchRules.tick(dives(s, 903), t0.add(_day));
      expect(s.launch.pass.points, NightPass.islandADay + 1);
    });

    test('a reached step pays once', () {
      final s = PassRules.buy(points(LaunchRules.tick(played(), t0), 45), t0);
      expect(PassRules.reached(s.launch.pass), 2);
      expect(PassRules.ready(s), 2);
      final a = PassRules.claim(s, 1);
      expect(a.stars, s.stars + NightPass.gift(1).stars);
      expect(identical(PassRules.claim(a, 1), a), isTrue);
      expect(identical(PassRules.claim(s, 3), s), isTrue);
      expect(identical(PassRules.claim(s, 0), s), isTrue);
      expect(identical(PassRules.claim(s, 31), s), isTrue);
    });

    test('take all pays what the button says', () {
      final s = PassRules.buy(points(LaunchRules.tick(played(), t0), 610), t0);
      final r = PassRules.waiting(s);
      final a = PassRules.claimAll(s);
      expect(a.stars - s.stars, r.stars);
      expect(a.shards - s.shards, r.shards);
      expect(PassRules.ready(a), 0);
      expect(a.launch.pass.taken, hasLength(NightPass.steps));
    });

    test('after 30 days a new season; nothing reached is lost', () {
      final s = PassRules.buy(points(LaunchRules.tick(played(), t0), 200), t0);
      final still = LaunchRules.tick(
        s,
        t0.add(_day * 30 - const Duration(seconds: 1)),
      );
      expect(still.launch.pass.season, 1);
      final a = LaunchRules.tick(s, t0.add(_day * 30));
      expect(a.launch.pass.season, 2);
      expect(a.launch.pass.points, 0);
      expect(a.launch.pass.taken, isEmpty);
      expect(a.stars - s.stars, PassRules.waiting(s).stars);
      // Months away skip no more than one season.
      expect(LaunchRules.tick(s, t0.add(_day * 200)).launch.pass.season, 2);
      // A clock set back changes nothing.
      expect(LaunchRules.tick(a, t0.subtract(_day * 9)).launch.pass.season, 2);
    });

    test('no gift without the pass; bought late, every step reached pays', () {
      final s = points(LaunchRules.tick(played(), t0), 100);
      expect(PassRules.reached(s.launch.pass), 5);
      expect(PassRules.ready(s), 0);
      expect(PassRules.waiting(s).isEmpty, isTrue);
      expect(identical(PassRules.claim(s, 1), s), isTrue);
      expect(identical(PassRules.claimAll(s), s), isTrue);
      final a = Engine.grantPurchase(s, 'night_pass', 'token-1', t0);
      expect(PassRules.ready(a), 5);
      expect(PassRules.claimAll(a).stars, greaterThan(s.stars));
    });

    test('it is for one season; an unbought season pays nothing', () {
      final s = points(LaunchRules.tick(played(), t0), 200);
      final next = LaunchRules.tick(s, t0.add(_day * 30));
      expect(next.launch.pass.season, 2);
      expect(next.stars, s.stars);
      final b = LaunchRules.tick(PassRules.buy(s, t0), t0.add(_day * 30));
      expect(b.launch.pass.bought, isFalse);
      final again = Engine.grantPurchase(b, 'night_pass', 'token-2', t0);
      expect(again.launch.pass.bought, isTrue);
    });

    test('a second payment in one season counts for the next one', () {
      // Paid in cash, bought again another way, and then the cash clears.
      var s = points(LaunchRules.tick(played(), t0), 45);
      s = Engine.grantPurchase(s, 'night_pass', 'token-1', t0);
      s = Engine.grantPurchase(s, 'night_pass', 'token-2', t0);
      s = Engine.grantPurchase(s, 'night_pass', 'token-2', t0);
      s = GameState.fromJson(s.toJson());
      s = LaunchRules.tick(s, t0.add(_day * 30));
      expect((s.launch.pass.season, s.launch.pass.bought), (2, true));
      s = LaunchRules.tick(s, t0.add(_day * 60));
      expect((s.launch.pass.season, s.launch.pass.bought), (3, false));
    });

    test('a payment from before the first season is not lost', () {
      final s = PassRules.buy(played(), t0);
      expect(LaunchRules.tick(s, t0).launch.pass.bought, isTrue);
    });

    test('the Midnight Pass adds a row; the upgrade adds only that', () {
      for (var i = 1; i <= NightPass.steps; i++) {
        expect(NightPass.gift(i, midnight: true).isEmpty, isFalse);
      }
      final s = points(LaunchRules.tick(played(), t0), 100);
      final both = Engine.grantPurchase(s, 'midnight_pass', 'm1', t0);
      expect(PassRules.ready(both), 10);
      final night = Engine.grantPurchase(s, 'night_pass', 'n1', t0);
      expect(PassRules.canClaim(night.launch.pass, 1, midnight: true), isFalse);
      final took = PassRules.claimAll(night);
      final up = Engine.grantPurchase(took, 'midnight_upgrade', 'u1', t0);
      expect(PassRules.ready(up), 5, reason: 'the first row stays taken');
      final all = PassRules.claimAll(up);
      expect(all.stars, PassRules.claimAll(both).stars);
      expect(all.stars, greaterThan(took.stars));
      expect(all.shards, PassRules.claimAll(both).shards);
      expect(PassRules.ready(all), 0);
      // The next season starts without either.
      final next = LaunchRules.tick(all, t0.add(_day * 30)).launch.pass;
      expect((next.bought, next.midnight), (false, false));
      expect(next.midnightTaken, isEmpty);
    });

    test('a row paid for twice counts for the next season', () {
      (bool, bool) has(GameState s) =>
          (s.launch.pass.bought, s.launch.pass.midnight);
      final start = LaunchRules.tick(played(), t0);
      GameState pay(List<String> ids) {
        var s = start;
        for (final (i, id) in ids.indexed) {
          s = Engine.grantPurchase(s, id, 'token-$i', t0);
        }
        return s;
      }

      GameState later(GameState s, int days) =>
          LaunchRules.tick(s, t0.add(_day * days));

      // The Night Pass, then the whole Midnight Pass: its first row waits.
      var s = pay(['night_pass', 'midnight_pass']);
      expect(has(s), (true, true));
      expect(has(s = later(s, 30)), (true, false));
      expect(has(later(s, 60)), (false, false));
      // Both rows twice.
      s = pay(['midnight_pass', 'midnight_pass']);
      expect(has(s = later(s, 30)), (true, true));
      expect(has(later(s, 60)), (false, false));
      // The upgrade as it is meant leaves nothing over.
      s = pay(['night_pass', 'midnight_upgrade']);
      expect(has(s), (true, true));
      expect(has(later(s, 30)), (false, false));
    });

    test('in the last three days a payment counts for the next season', () {
      final start = points(LaunchRules.tick(played(), t0), 200);
      final late = t0.add(_day * 27);
      final before = late.subtract(const Duration(milliseconds: 1));
      expect(PassRules.sellsNext(start, before), isFalse);
      expect(PassRules.sellsNext(start, late), isTrue);
      GameState pay(GameState s, String id, [DateTime? at]) =>
          Engine.grantPurchase(s, id, 't-$id', at ?? late);
      GameState nextSeason(GameState s) =>
          LaunchRules.tick(GameState.fromJson(s.toJson()), t0.add(_day * 30));
      (bool, bool) has(GameState s) =>
          (s.launch.pass.bought, s.launch.pass.midnight);
      const both = [NightPass.productId, NightPass.midnightId];

      expect(PassRules.offers(start, before), both);
      expect(has(pay(start, 'night_pass', before)), (true, false));

      // Nothing now, everything in the season to come, and only in that one.
      expect(PassRules.offers(start, late), both);
      final night = pay(start, 'night_pass');
      expect(has(night), (false, false));
      expect(PassRules.ready(night), 0);
      expect(has(nextSeason(night)), (true, false));
      expect(has(LaunchRules.tick(nextSeason(night), t0.add(_day * 60))), (
        false,
        false,
      ));

      // The upgrade only follows a Night Pass for that same season.
      expect(PassRules.offers(night, late), [NightPass.upgradeId]);
      final up = pay(night, 'midnight_upgrade');
      expect(PassRules.offers(up, late), isEmpty);
      expect(has(nextSeason(up)), (true, true));
      expect(has(LaunchRules.tick(nextSeason(up), t0.add(_day * 60))), (
        false,
        false,
      ));
      final midnight = pay(start, 'midnight_pass');
      expect(PassRules.offers(midnight, late), isEmpty);
      expect(has(nextSeason(midnight)), (true, true));

      // Whoever has this season's pass keeps it, and buys the next one whole.
      final owner = pay(start, 'midnight_pass', t0);
      expect(PassRules.offers(owner, before), isEmpty);
      expect(PassRules.offers(owner, late), both);
      final again = pay(owner, 'night_pass');
      expect(has(again), (true, true));
      expect(PassRules.ready(again), PassRules.ready(owner));
      expect(has(nextSeason(again)), (true, false));

      // An upgrade bought for this season that clears late still joins it.
      final slow = pay(pay(start, 'night_pass', t0), 'midnight_upgrade');
      expect(has(slow), (true, true));
      expect(has(nextSeason(slow)), (false, false));

      // Cash that clears when the season is over, before the game noticed.
      final after = pay(start, 'night_pass', t0.add(_day * 31));
      expect(has(nextSeason(after)), (true, false));
    });

    test('gifts taken while the pass was free stay taken', () {
      final p = PassState.fromJson(const {
        'season': 1,
        'points': 60,
        'free': [1, 2],
        'paid': <int>[],
        'bought': false,
      });
      expect(p.taken, {1, 2});
      expect(PassRules.canClaim(p, 3), isFalse);
      expect(PassRules.canClaim(p.copyWith(bought: true), 1), isFalse);
      expect(PassRules.canClaim(p.copyWith(bought: true), 3), isTrue);
    });
  });

  group('island packs', () {
    GameState landed(IslandId id) => LaunchRules.tick(
      played().copyWith(islands: played().islands.copyWith(visited: {id})),
      t0,
    );

    test('offered for 48 hours after the first arrival, once', () {
      expect(LaunchRules.tick(played(), t0).launch.packUntil, isEmpty);
      for (final id in IslandId.values) {
        final s = landed(id);
        expect(LaunchRules.packOffered(s, id, t0), isTrue);
        expect(
          LaunchRules.packOffered(s, id, t0.add(const Duration(hours: 48))),
          isFalse,
        );
        // It never opens again.
        final later = LaunchRules.tick(s, t0.add(_day * 10));
        expect(LaunchRules.packOffered(later, id, t0.add(_day * 10)), isFalse);
      }
    });

    test('pays the island’s money, the look and four hours of 2x', () {
      for (final id in IslandId.values) {
        final s = landed(id);
        final money = LaunchRules.packMoney(s, id);
        expect(money, greaterThanOrEqualTo(IslandPacks.least[id]!));
        double purse(GameState g) => switch (id) {
          IslandId.sleepsea => g.islands.sea.deepglow,
          IslandId.stargarden => g.islands.garden.dust,
          IslandId.dunes => g.islands.dunes.sand,
        };
        final product = IslandPacks.ids[id]!;
        final a = Engine.grantPurchase(s, product, 'token-1', t0);
        expect(purse(a) - purse(s), closeTo(money, 0.001));
        expect(a.launch.packs, {id});
        expect(
          a.boostEndMs - t0.millisecondsSinceEpoch,
          4 * Duration.millisecondsPerHour,
        );
        expect(
          identical(Engine.grantPurchase(a, product, 'token-1', t0), a),
          isTrue,
        );
        // A second purchase of it can't pay twice.
        expect(
          purse(Engine.grantPurchase(a, product, 'token-2', t0)),
          purse(a),
        );
      }
    });

    test('bought where the island was never seen, it pays in stars', () {
      final a = Engine.grantPurchase(played(), 'pack_dunes', 'late', t0);
      expect(a.stars, played().stars + IslandPacks.starsUnseen);
      expect(a.islands.dunes.sand, 0);
      expect(a.launch.packs, {IslandId.dunes});
    });

    test('a restore brings back the look, not the money', () {
      final s = landed(IslandId.sleepsea);
      final a = Engine.restoreOwned(s, ['pack_sleepsea']);
      expect(a.launch.packs, {IslandId.sleepsea});
      expect(a.islands.sea.deepglow, s.islands.sea.deepglow);
    });
  });

  group('Opening Night', () {
    tearDown(Tuning.reset);

    test('a week that begins ten minutes into the first day', () {
      expect(LaunchRules.tick(played(seconds: 599), t0).launch.openingMs, 0);
      final s = Engine.tick(
        played(seconds: 600),
        0.1,
        t0,
        FixedRandomSource(0.5),
      );
      expect(s.launch.openingMs, t0.millisecondsSinceEpoch);
      final e = EventRules.active(t0, s)!;
      expect(e.name, 'Opening Night');
      expect(e.length, const Duration(days: 7));
      expect(EventRules.active(t0.add(_day * 6), s), same(e));
      expect(EventRules.active(t0.add(_day * 7), s)?.name, isNot(e.name));
      expect(GameEvents.byId(e.id), same(e));
    });

    test('not for players who come after it closed', () {
      Tuning.apply({
        'opening_until_day':
            (t0.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay)
                .toDouble(),
      });
      expect(LaunchRules.tick(played(seconds: 900), t0).launch.openingMs, 0);
    });

    test('goes before a festival, which can follow', () {
      final fest = GameEvents.edition(3);
      final at = DateTime.fromMillisecondsSinceEpoch(fest.startMs + 1000);
      final before = at.subtract(_day).millisecondsSinceEpoch;
      var s = LaunchRules.tick(
        played(seconds: 900).copyWith(installMs: before),
        at,
      );
      expect(EventRules.active(at)!.id, fest.id);
      expect(EventRules.active(at, s)!.name, 'Opening Night');
      s = EventRules.tick(s, 0.1, at);
      expect(s.event!.id, startsWith('opening_'));
      // Someone in the middle of a festival plays it to the end first.
      final busy = EventRules.tick(played(seconds: 900), 0.1, at);
      expect(busy.event!.id, fest.id);
      expect(LaunchRules.tick(busy, at).launch.openingMs, 0);
    });

    test('its seventh goal gives the keepsake', () {
      var s = LaunchRules.tick(played(seconds: 900), t0);
      s = EventRules.tick(s, 0, t0);
      final e = EventRules.active(t0, s)!;
      GameState earn(double v) => EventRules.tick(
        s.copyWith(event: s.event!.copyWith(earned: v)),
        1,
        t0.add(const Duration(seconds: 1)),
      );
      expect(earn(e.goals[5].target).launch.keepsake, isFalse);
      expect(earn(e.goals[6].target).launch.keepsake, isTrue);
    });
  });

  group('a clock that ran ahead and was put right', () {
    final far = t0.add(const Duration(days: 400));

    test('the Night Pass ends 30 days from now, its points kept', () {
      var s = LaunchRules.tick(played(), far);
      s = LaunchRules.tick(points(s, 70), t0);
      final p = s.launch.pass;
      expect(PassRules.endMs(p), t0.add(_day * 30).millisecondsSinceEpoch);
      expect((p.season, p.points), (1, 70));
    });

    test('Opening Night runs now, with its goals kept', () {
      var s = LaunchRules.tick(played(seconds: 700), far);
      s = EventRules.tick(s, 0.1, far);
      s = s.copyWith(event: s.event!.copyWith(goalsReached: 3));
      s = LaunchRules.tick(s, t0);
      final e = Engine.activeEvent(t0, s)!;
      expect(e.name, 'Opening Night');
      expect(EventRules.timeLeft(t0, s), const Duration(days: 7));
      s = EventRules.tick(s, 0.1, t0);
      expect(s.event!.id, e.id);
      expect(s.event!.goalsReached, 3, reason: 'no goal is paid twice');
    });

    test('a pack is offered for two days, not for a year', () {
      final been = played();
      var s = LaunchRules.tick(
        been.copyWith(
          islands: been.islands.copyWith(visited: {IslandId.sleepsea}),
        ),
        far,
      );
      s = LaunchRules.tick(s, t0);
      expect(LaunchRules.packOffered(s, IslandId.sleepsea, t0), isTrue);
      final later = t0.add(const Duration(hours: IslandPacks.hours));
      expect(LaunchRules.packOffered(s, IslandId.sleepsea, later), isFalse);
    });

    test('an ad offer leaves in seconds, not in a year', () {
      var s = OfferRules.afterNightmare(played(seconds: 7200), far);
      expect(s.offers.open, isNotEmpty);
      s = OfferRules.tick(s, t0);
      final soon = t0.add(const Duration(minutes: 1));
      expect(OfferRules.showing(s, null, soon), isNull);
    });

    test('the review can be asked for again', () {
      final before = played();
      var s = ReviewRules.asked(before, far);
      s = LaunchRules.tick(s, t0);
      s = ReviewRules.happy(
        before,
        s.copyWith(dawnCount: 3),
        t0.add(_day * 31),
      );
      expect(s.launch.reviewDue, isTrue);
    });

    test('a right clock changes nothing', () {
      final s = LaunchRules.tick(played(seconds: 700), t0);
      expect(identical(LaunchRules.tick(s, t0), s), isTrue);
    });
  });

  test('damaged launch data can’t break the game', () {
    for (final raw in <Object?>[
      null,
      5,
      {'pass': 'x', 'packs': 3, 'surveys': 'no', 'packUntil': []},
      {
        'pass': {
          'points': 1e300,
          'free': [-1, 99, 'x', 3],
          'today': -4,
          'season': -2,
        },
        'packs': ['atlantis'],
        'surveys': [-3, 1e30, 3],
      },
    ]) {
      final l = LaunchState.fromJson(
        raw is Map ? raw.cast<String, Object?>() : const {},
      );
      expect(l.pass.points, inInclusiveRange(0, NightPass.points));
      expect(l.pass.taken.difference({3}), isEmpty);
      expect(l.packs, isEmpty);
      final s = played(seconds: 900).copyWith(launch: l);
      expect(() => LaunchRules.tick(s, t0), returnsNormally);
    }
  });

  group('the review prompt', () {
    GameState dawns(int n) => played().copyWith(dawnCount: n);

    test('comes after the third Dawn or the first island only', () {
      expect(ReviewRules.due(ReviewRules.happy(dawns(1), dawns(2), t0)), false);
      expect(ReviewRules.due(ReviewRules.happy(dawns(2), dawns(3), t0)), true);
      expect(ReviewRules.due(ReviewRules.happy(dawns(3), dawns(4), t0)), false);
      final arrived = played().copyWith(
        islands: played().islands.copyWith(visited: {IslandId.sleepsea}),
      );
      expect(ReviewRules.due(ReviewRules.happy(played(), arrived, t0)), true);
    });

    test('once in 30 days at most, and it can be turned off', () {
      final asked = ReviewRules.asked(dawns(2), t0);
      GameState third(int day) => ReviewRules.happy(
        asked,
        asked.copyWith(dawnCount: 3),
        t0.add(_day * day),
      );
      expect(ReviewRules.due(third(29)), isFalse);
      expect(ReviewRules.due(third(30)), isTrue);
      Tuning.apply({'review_on': 0});
      addTearDown(Tuning.reset);
      expect(ReviewRules.due(third(30)), isFalse);
    });
  });

  group('the questions', () {
    test('five on day 3 and five on day 10, each once', () {
      final s = played();
      // Installed the day before t0.
      DateTime day(int n) => t0.add(_day * (n - 2));
      expect(SurveyRules.due(s, day(2)), isNull);
      expect(SurveyRules.due(s, day(3)), 3);
      expect(SurveyRules.due(s, day(10)), 10);
      final one = SurveyRules.done(s, 3, answered: true);
      expect(one.stars, s.stars + Surveys.stars);
      expect(SurveyRules.due(one, day(9)), isNull);
      expect(SurveyRules.due(one, day(10)), 10);
      expect(SurveyRules.done(one, 3, answered: true).stars, one.stars);
      expect(SurveyRules.done(s, 3, answered: false).stars, s.stars);
      for (final d in Surveys.days) {
        expect(Surveys.questions[d], hasLength(5));
      }
    });
  });

  group('remote values', () {
    tearDown(Tuning.reset);

    test('only sensible ones are taken', () {
      Tuning.apply({
        'income': 50,
        'sea_income': double.nan,
        'garden_income': 1.5,
        'made_up': 3,
      });
      expect(Tuning.income.value, 1);
      expect(Tuning.sea.value, 1);
      expect(Tuning.garden.value, 1.5);
      Tuning.apply(const {});
      expect(Tuning.garden.value, 1, reason: 'gone on the server: gone here');
    });

    test('every knob does something', () {
      final s = played(seconds: 40 * 60);
      final fest = GameEvents.edition(3).startMs;
      final income = Economy.globalMultiplier(s, boosted: false);
      Tuning.apply({
        'income': 1.5,
        'offers_a_day': 0,
        'offers_after_minutes': 60,
        'festival_shift_days': 2,
      });
      expect(Economy.globalMultiplier(s, boosted: false), income * 1.5);
      expect(Offers.dailyCeiling, 0);
      expect(Offers.quietSeconds, 3600);
      expect(
        GameEvents.edition(3).startMs - fest,
        2 * Duration.millisecondsPerDay,
      );
      expect(
        GameEvents.nextAfter(fest)!.startMs,
        GameEvents.edition(3).startMs,
      );
    });
  });

  test('the milestones start empty and only grow', () {
    expect(Funnel.reached(GameState.initial(0)), isEmpty);
    expect(Funnel.reached(played()), {'tutorial_done'});
    expect(Funnel.steps.keys, contains('dawn_1'));
  });
}
