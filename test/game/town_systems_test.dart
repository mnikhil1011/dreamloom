import 'dart:convert';

import 'package:dreamloom/config/companions.dart';
import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

const _rng = FixedRandomSource(0.5);

DateTime _at(int seconds) => t0.add(Duration(seconds: seconds));

void main() {
  group('unlocks and districts', () {
    test('the schedule opens in order as the town grows', () {
      var s = freshGame();
      final order = <String>[];
      for (final double need in [
        0.0,
        20,
        50,
        400,
        2e3,
        5e3,
        2e4,
        5e4,
        3e5,
        2e6,
        2e7,
      ]) {
        s = UnlockRules.update(s.copyWith(totalEarned: need));
        for (final u in Unlocks.schedule) {
          if (s.unlocked.contains(u.id) && !order.contains(u.id)) {
            order.add(u.id);
          }
        }
      }
      final expected = [
        for (final u in Unlocks.schedule)
          if (order.contains(u.id)) u.id,
      ];
      expect(order, expected);
      expect(order.first, 'well');
      expect(order, containsAll(['post', 'well_keeper', 'works', 'market']));
    });

    test('next unlock says what it needs', () {
      final s = freshGame();
      final next = Engine.nextUnlock(s)!;
      expect(next.def.id, 'post');
      expect(next.fraction, inInclusiveRange(0, 1));
      expect(next.text, isNotEmpty);
    });

    test('districts have map cells, teasers and stations', () {
      final views = Engine.districts(freshGame());
      expect(views.length, Districts.all.length);
      expect(views.first.open, isTrue, reason: 'Lantern Square');
      expect(views.skip(1).every((d) => !d.open), isTrue);
      for (final v in views) {
        expect(v.def.teaser, isNotEmpty);
        expect(v.def.x + v.def.w, lessThanOrEqualTo(Districts.width));
        expect(v.def.y + v.def.h, lessThanOrEqualTo(Districts.height));
        if (!v.open) expect(v.progress, isNotNull);
      }
      final rich = freshGame().copyWith(totalEarned: 1e30, dawnCount: 1);
      expect(Engine.districts(rich).every((d) => d.open), isTrue);
      expect(
        Engine.musicLevel(rich),
        greaterThan(Engine.musicLevel(freshGame())),
      );
    });

    test('a newly opened station is built and logged once', () {
      final s = freshGame().copyWith(totalEarned: 8e4);
      final u = UnlockRules.update(s);
      expect(u.unlocked, containsAll(['post', 'lantern']));
      expect(u.post.level, 1);
      expect(u.station(StationId.lantern).stock, greaterThan(0));
      expect(identical(UnlockRules.update(u), u), isTrue);
    });
  });

  group('map moments', () {
    GameState open() => gameWithLooms(level: 10, helpers: true).copyWith(
      dreamlight: 1e9,
      unlocked: {
        ...classicUnlocks,
        'works',
        'boulevard',
        'market',
        'library',
        'edge',
      },
      nightmareTimer: 1e9,
      lucid: const LucidState(nextMs: 1 << 50),
    );

    test('they come 1 to 10 minutes apart, never more than one at once', () {
      var s = open();
      final seen = <int>[];
      for (var t = 0; t < 7200; t++) {
        s = Engine.tick(s, 1, _at(t), _rng);
        final v = Engine.moments(s, _at(t));
        final own = v.where((m) => m.kind != MomentKind.parade).toList();
        expect(
          own.length,
          lessThanOrEqualTo(1),
          reason: '$t ${own.map((m) => m.kind)}',
        );
        if (own.isNotEmpty && !seen.contains(own.first.seq)) {
          seen.add(own.first.seq);
        }
      }
      // Two hours: about one every 2 to 5 minutes.
      expect(seen.length, inInclusiveRange(20, 60));
    });

    test('moments are seeded: the same install sees the same ones', () {
      var a = open();
      var b = open();
      for (var t = 0; t < 300; t++) {
        a = Engine.tick(a, 1, _at(t), _rng);
        b = Engine.tick(b, 1, _at(t), _rng);
      }
      expect(jsonEncode(a.moments.toJson()), jsonEncode(b.moments.toJson()));
    });

    test('tapping each kind pays once and clears it', () {
      final base = open();
      final now = _at(0);
      for (final kind in [
        MomentKind.fallingStar,
        MomentKind.sleepwalker,
        MomentKind.jammedLoom,
        MomentKind.merchant,
        MomentKind.mist,
      ]) {
        final s = base.copyWith(
          moments: MomentBoard(
            active: [
              MapMoment(
                seq: 3,
                kind: kind,
                untilMs: ms(now) + 10000,
                target: kind == MomentKind.jammedLoom
                    ? MapMoment.loomTarget
                    : -1,
                price: 10,
                sinceMs: ms(now),
              ),
            ],
            nextMs: ms(now) + 60000,
            seq: 3,
          ),
        );
        final t = Engine.tapMoment(s, 3, now);
        expect(identical(t, s), isFalse, reason: kind.name);
        expect(t.moments.active, isEmpty, reason: kind.name);
        expect(t.stats.momentsCaught, 1, reason: kind.name);
        expect(identical(Engine.tapMoment(t, 3, now), t), isTrue);
      }
    });

    test('a falling star on an oversized well pays no more than the looms '
        'could spin', () {
      final now = _at(0);
      final big = open();
      final s = big
          .withStation(
            StationId.well,
            big.well.copyWith(level: 300, stock: 1e300),
          )
          .copyWith(
            moments: MomentBoard(
              active: [
                MapMoment(
                  seq: 4,
                  kind: MomentKind.fallingStar,
                  untilMs: ms(now) + 10000,
                  target: -1,
                  price: 0,
                  sinceMs: ms(now),
                ),
              ],
              nextMs: ms(now) + 60000,
              seq: 4,
            ),
          );
      final t = Engine.tapMoment(s, 4, now);
      final most =
          Pipeline.loomsCapacity(s) *
          Moments.starSeconds *
          Economy.globalMultiplier(s, boosted: false);
      expect(t.totalEarned - s.totalEarned, lessThanOrEqualTo(most * 1.0001));
    });

    test('a jam slows its loom until tapped; nothing runs while away', () {
      final s = open().copyWith(
        moments: MomentBoard(
          active: [
            MapMoment(
              seq: 1,
              kind: MomentKind.jammedLoom,
              untilMs: ms(t0) + 60000,
              target: MapMoment.loomTarget,
              sinceMs: ms(t0),
            ),
          ],
          nextMs: ms(t0) + 120000,
          seq: 1,
        ),
      );
      final slowed = Pipeline.ratesAt(s, t0).looms[0];
      final clear = Pipeline.ratesAt(Engine.tapMoment(s, 1, t0), t0).looms[0];
      expect(slowed, closeTo(clear * Moments.jamFactor, clear * 1e-9));
      final away = Engine.computeOffline(s, t0.add(const Duration(hours: 1)));
      final plain = Engine.computeOffline(
        s.copyWith(moments: const MomentBoard()),
        t0.add(const Duration(hours: 1)),
      );
      expect(away.earned, closeTo(plain.earned, plain.earned * 1e-9));
    });

    test('the Night Usher guides sleepwalkers on his own', () {
      var s = open();
      s = s.withStation(
        StationId.boulevard,
        s.station(StationId.boulevard).copyWith(keeper: true, keeperLevel: 1),
      );
      final now = _at(0);
      s = s.copyWith(
        moments: MomentBoard(
          active: [
            MapMoment(
              seq: 2,
              kind: MomentKind.sleepwalker,
              untilMs: ms(now) + 20000,
              sinceMs: ms(now),
            ),
          ],
          nextMs: ms(now) + 60000,
          seq: 2,
        ),
      );
      final t = MomentRules.tick(s, 0.1, now);
      expect(t.moments.active, isEmpty);
      expect(t.dreamlight, greaterThan(s.dreamlight));
    });
  });

  group('lessons', () {
    test('the first lesson is the well; seen lessons are not due again', () {
      var s = freshGame();
      expect(Engine.lessonDue(s, t0)!.id, 'well');
      s = Engine.markLessonSeen(s, 'well');
      expect(Engine.lessonDue(s, t0)!.id, 'loom');
      expect(identical(Engine.markLessonSeen(s, 'well'), s), isTrue);
      expect(identical(Engine.markLessonSeen(s, 'no_such'), s), isTrue);
    });

    test('every lesson id is unique and covers the old systems too', () {
      final ids = Lessons.all.map((l) => l.id).toList();
      expect(ids.toSet().length, ids.length);
      expect(
        ids,
        containsAll([
          'moon_tree',
          'cards',
          'missions',
          'rare_dreams',
          'events',
          'towns',
          'shop',
        ]),
      );
      for (final u in Unlocks.schedule) {
        expect(ids, contains(u.id), reason: 'a lesson for ${u.id}');
      }
    });

    test('seen lessons round-trip and unknown ids are dropped', () {
      final s = freshGame().copyWith(seenLessons: {'well', 'post'});
      final json = s.toJson()..['seenLessons'] = ['well', 'post', 'bogus'];
      final again = GameState.fromJson(json);
      expect(again.seenLessons, {'well', 'post'});
    });
  });

  group('minigames', () {
    GameState edge() => gameWithLooms(
      level: 10,
      helpers: true,
    ).copyWith(dreamlight: 1e15, unlocked: {...classicUnlocks, 'edge'});

    test('build, then three plays a day, one more per tower level, max 5', () {
      var s = Engine.buildMinigame(edge(), 'nightmare_run', t0);
      expect(s.minigame('nightmare_run').level, 1);
      expect(MinigameRules.playsLeft(s, 'nightmare_run', t0), 3);
      for (var i = 0; i < 3; i++) {
        s = Engine.startMinigame(s, 'nightmare_run', t0);
        s = Engine.finishMinigame(s, 'nightmare_run', 500, t0).state;
      }
      expect(MinigameRules.playsLeft(s, 'nightmare_run', t0), 0);
      expect(
        identical(Engine.startMinigame(s, 'nightmare_run', t0), s),
        isTrue,
      );
      // Plays recharge over the day.
      expect(MinigameRules.playsLeft(s, 'nightmare_run', _at(8 * 3600 + 1)), 1);
      final def = Minigames.byId['nightmare_run']!;
      for (var l = 1; l < Minigames.maxLevel; l++) {
        s = Engine.buildMinigame(s, 'nightmare_run', t0);
      }
      expect(MinigameRules.maxPlays(s, def), 5);
    });

    test('a play pays exactly once, even after a restart mid-play', () {
      var s = Engine.buildMinigame(edge(), 'nightmare_run', t0);
      s = Engine.startMinigame(s, 'nightmare_run', t0);
      // The app is killed: the save is reloaded.
      s = decodeSave(encodeSave(s));
      expect(MinigameRules.inProgress(s, 'nightmare_run', _at(60)), isTrue);
      expect(
        identical(Engine.startMinigame(s, 'nightmare_run', _at(60)), s),
        isTrue,
      );
      final shards = s.shards;
      final r = Engine.finishMinigame(s, 'nightmare_run', 1000, _at(60));
      expect(r.tier, MinigameTier.gold);
      expect(r.state.shards, greaterThan(shards));
      expect(r.state.minigame('nightmare_run').best, 1000);
      final again = Engine.finishMinigame(
        r.state,
        'nightmare_run',
        1000,
        _at(61),
      );
      expect(identical(again.state, r.state), isTrue);
      expect(again.tier, isNull);
    });

    test('Bottle the Nightmare: unlimited with a 4-minute cooldown', () {
      var s = Engine.buildMinigame(edge(), 'bottle', t0);
      s = Engine.startMinigame(s, 'bottle', t0);
      final r = Engine.finishMinigame(s, 'bottle', 9, _at(30));
      expect(r.tier, MinigameTier.gold);
      expect(r.dreamlight, greaterThan(0));
      expect(r.state.companions.nook.length, 1, reason: 'a tamed nightmare');
      expect(r.state.companions.essence, greaterThan(0));
      final boosted = flowStations.any(
        (id) => r.state.station(id).boostEndMs > ms(_at(30)),
      );
      expect(boosted, isTrue, reason: 'a 10-minute station boost');
      expect(
        identical(Engine.startMinigame(r.state, 'bottle', _at(60)), r.state),
        isTrue,
      );
      expect(
        identical(Engine.startMinigame(r.state, 'bottle', _at(241)), r.state),
        isFalse,
      );
    });

    test('not before Nightmare Edge; the four later games are data only', () {
      final s = gameWithLooms(dreamlight: 1e8);
      expect(
        MinigameRules.available(s, Minigames.byId['nightmare_run']!),
        isFalse,
      );
      expect(
        identical(Engine.buildMinigame(s, 'nightmare_run', t0), s),
        isTrue,
      );
      expect(Minigames.all.length, 6);
      expect(Minigames.shipped.map((m) => m.id), ['nightmare_run', 'bottle']);
      final open = edge();
      expect(identical(Engine.buildMinigame(open, 'haggle', t0), open), isTrue);
    });
  });

  group('companions', () {
    GameState nook(int eggs) => freshGame().copyWith(
      companions: CompanionsState(
        nook: [for (var i = 0; i < eggs; i++) ms(t0)],
      ),
    );

    test('tamed nightmares wake after a night; picks are deterministic', () {
      final egg = freshGame().copyWith(
        companions: CompanionsState(nook: [ms(t0) + 3600000]),
      );
      expect(Engine.hatch(egg, t0).woke, isEmpty);
      final r = Engine.hatch(egg, t0.add(const Duration(hours: 2)));
      expect(r.woke.length, 1);
      expect(r.state.companions.active, [r.woke.first]);
      final again = Engine.hatch(egg, t0.add(const Duration(hours: 2)));
      expect(again.woke, r.woke);
      // Dawn counts as the night.
      final dawned = CompanionRules.wakeAtDawn(egg, t0);
      expect(Engine.hatch(dawned, t0).woke.length, 1);
    });

    test('repeats become feed; levels stop at 5', () {
      var s = nook(3);
      for (var i = 0; i < 40; i++) {
        s = Engine.hatch(
          s.copyWith(companions: s.companions.copyWith(nook: [ms(t0)])),
          t0,
        ).state;
      }
      expect(s.companions.levels.values.every((l) => l <= 5), isTrue);
      expect(s.companions.levels.length, greaterThan(3));
    });

    test('one active slot, a second from the Moon Tree; perks apply', () {
      var s = gameWithLooms(level: 10, helpers: true).copyWith(
        companions: const CompanionsState(
          levels: {'puddlemoth': 2, 'starwing': 1},
        ),
      );
      final plain = Pipeline.wellRate(s);
      s = Engine.setActiveCompanion(s, 'puddlemoth');
      expect(Pipeline.wellRate(s), closeTo(plain * 1.10, plain * 1e-9));
      expect(
        identical(Engine.setActiveCompanion(s, 'starwing', slot: 1), s),
        isTrue,
      );
      final tree = s.copyWith(skills: {...s.skills, 'help_kin'});
      final two = Engine.setActiveCompanion(tree, 'starwing', slot: 1);
      expect(two.companions.active, ['puddlemoth', 'starwing']);
      expect(
        identical(Engine.setActiveCompanion(s, 'dawnfeather'), s),
        isTrue,
        reason: 'not owned',
      );
    });

    test('pets eat dreamlight, ghosts essence', () {
      var s = freshGame().copyWith(
        dreamlight: 1e9,
        companions: const CompanionsState(
          levels: {'snorebat': 1, 'boo_hum': 1},
          essence: 100,
        ),
      );
      final pet = Engine.feedCompanion(s, 'snorebat');
      expect(pet.companions.levelOf('snorebat'), 2);
      expect(pet.dreamlight, lessThan(s.dreamlight));
      expect(pet.companions.essence, 100);
      final ghost = Engine.feedCompanion(s, 'boo_hum');
      expect(ghost.companions.levelOf('boo_hum'), 2);
      expect(ghost.companions.essence, lessThan(100));
      expect(ghost.dreamlight, s.dreamlight);
      s = s.copyWith(companions: s.companions.copyWith(essence: 0));
      expect(identical(Engine.feedCompanion(s, 'boo_hum'), s), isTrue);
    });

    test('nine companions in three families', () {
      expect(Companions.all.length, 9);
      for (final f in CompanionFamily.values) {
        expect(Companions.all.where((c) => c.family == f).length, 3);
      }
    });
  });

  group('workers', () {
    test('each keeper and helper with level, rarity and outfit', () {
      var s = gameWithLooms(level: 10, helpers: true);
      s = s.withStation(StationId.well, s.well.copyWith(keeperLevel: 10));
      final w = Engine.workers(s);
      final well = w.firstWhere((x) => x.station == StationId.well);
      expect(well.name, 'Well-keeper');
      expect(well.level, 10);
      expect(well.outfit, 2);
      expect(w.where((x) => x.station == StationId.looms).length, 8);
      expect(w.where((x) => x.name == 'Carrier').length, s.post.carriers);
    });
  });
}
