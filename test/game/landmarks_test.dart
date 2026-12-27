import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/growth.dart';
import 'package:dreamloom/config/landmarks.dart';
import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/landmark_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

final t0 = DateTime.utc(2027, 1, 10, 20);

/// A town at [level] with all it can have, every building finished.
GameState finished(int level) {
  var g = GameState.initial(t0.millisecondsSinceEpoch)
      .copyWith(tutorialStep: GameState.tutorialDone, dreamlight: 1e80);
  g = g.copyWith(growth: g.growth.copyWith(town: level + 0.1, builders: 3));
  for (final b in Roster.all.where((b) => b.level <= level)) {
    g = GrowthRules.raise(g, b.id);
  }
  for (var i = 0; i < g.looms.length; i++) {
    g = g.withLoom(
      i,
      g.looms[i].copyWith(level: Balance.maxLevel, hasHelper: true),
    );
  }
  for (final id in [StationId.well, StationId.post]) {
    g = g.withStation(
      id,
      g
          .station(id)
          .copyWith(level: Balance.maxLevel, carriers: 6, keeper: true),
    );
  }
  for (final v in Venues.all) {
    final st = g.venues.venue(v.id);
    if (st.level <= 0) continue;
    g = g.copyWith(
      venues: g.venues.withVenue(
        v.id,
        st.copyWith(level: VenueRules.topLevel(v)),
      ),
    );
  }
  return g;
}

double income(GameState g) => Economy.potentialIncome(g, boosted: false);

GameState merged(GameState g, GrandWorkDef d) => LandmarkRules.finish(
  g,
  d,
  LandmarkRules.parts(g, d).map((p) => p.id).join(','),
  t0.millisecondsSinceEpoch,
);

void main() {
  test('every landmark is made of buildings that exist, and opens later', () {
    expect(Landmarks.all.map((d) => d.id).toSet().length, Landmarks.all.length);
    for (final d in Landmarks.all) {
      expect(d.size, greaterThanOrEqualTo(2), reason: d.id);
      for (final p in d.parts) {
        final level =
            Roster.byId[p]?.level ?? Landmarks.of(p)?.level ?? _flow(p);
        expect(level, isNotNull, reason: '${d.id}: $p');
        expect(level, lessThanOrEqualTo(d.level), reason: '${d.id}: $p');
      }
      if (d.after case final a?) expect(Landmarks.byId, contains(a));
      expect(
        d.names.keys.toSet(),
        d.names.isEmpty
            ? isEmpty
            : Roster.venueOf(d.namedBy)!.choices.map((c) => c.pick).toSet(),
      );
    }
    // The first asks for two, the next halls for three.
    expect(
      [
        for (final d in Landmarks.all)
          if (d.looms > 0) d.looms,
      ],
      [2, 3, 3],
    );
  });

  test('two finished looms merge: six hours, and they work on till then', () {
    var g = finished(30);
    const d = Landmarks.hall1;
    expect(LandmarkRules.next(g), d);
    final before = income(g);
    g = LandmarkRules.merge(g, d, t0);
    final job = LandmarkRules.job(g, d.id)!;
    expect(job.kind, BuildKind.merge);
    expect(
      job.endMs - job.startMs,
      closeTo(LandmarkRules.seconds(g) * 1000, 2),
    );
    expect(income(g), closeTo(before, before * 1e-9));
    expect(LandmarkRules.into(g, job.to.split(',').first), d);
    expect(LandmarkRules.canMerge(g, d), isFalse);
    final stones = g.moonstones;
    final gems = g.stars;
    final done = GrowthRules.tick(
      g,
      t0.add(const Duration(hours: 6, minutes: 1)),
    );
    expect(LandmarkRules.stands(done, d.id), isTrue);
    expect(done.growth.jobs, isEmpty);
    expect(done.moonstones, stones + Landmarks.moonstones);
    expect(done.stars, greaterThanOrEqualTo(gems + Landmarks.gems));
    expect(done.looms.where((l) => !l.owned).length, 2);
    expect(done.growth.town, greaterThan(g.growth.town));
  });

  for (final d in Landmarks.all) {
    test('${d.id}: a merge never lowers what the town earns', () {
      var g = finished(d.level);
      // What has to stand before it.
      for (final e in Landmarks.all.take(Landmarks.all.indexOf(d))) {
        g = merged(g, e);
        for (var i = 0; i < g.looms.length; i++) {
          g = g.withLoom(i, g.looms[i].copyWith(level: Balance.maxLevel));
        }
      }
      expect(LandmarkRules.ready(g, d), isTrue, reason: d.id);
      final after = merged(g, d);
      expect(income(after), greaterThan(income(g) * 1.04));
      // With its levels it only goes up.
      final up = LandmarkRules.raised(after, d);
      expect(income(up), greaterThan(income(after)));
      expect(LandmarkRules.stands(after, d.id), isTrue);
    });
  }

  test('a loom built again costs more and beats all before it', () {
    final g = merged(finished(30), Landmarks.hall1);
    final i = g.looms.indexWhere((l) => !l.owned);
    final b = Roster.byId[Roster.loomId(i)]!;
    expect(GrowthRules.stage(g, b), BuildingStage.open);
    expect(
      GrowthRules.buildCost(g, b),
      closeTo((TownLevels.price(30) * b.dear).ceilToDouble(), 2),
    );
    var again = GrowthRules.raise(g, b.id);
    expect(again.looms[i].owned, isTrue);
    expect(again.looms[i].hasHelper, isTrue);
    again = again.withLoom(i, again.looms[i].copyWith(level: 300));
    expect(
      Economy.ownCapacity(again, i),
      greaterThan(20 * Economy.ownCapacity(finished(30), 7)),
    );
    // What went into the hall is still spun on top.
    expect(
      Economy.loomCapacity(again, i),
      greaterThan(Economy.ownCapacity(again, i)),
    );
  });

  test('homes and rides that merged still help, and can stand again', () {
    final g = finished(46);
    final music = VenueRules.music(g) * LandmarkRules.multiplier(g);
    final after = merged(g, Landmarks.spire);
    expect(
      VenueRules.music(after) * LandmarkRules.multiplier(after),
      closeTo(music * LandmarkRules.lift(1), music * 1e-9),
    );
    expect(
      Economy.supportMultiplier(after),
      closeTo(Economy.supportMultiplier(g), 1e-6),
    );
    for (final id in Landmarks.spire.parts) {
      expect(GrowthRules.isBuilt(after, id), isFalse);
      final again = GrowthRules.raise(after, id);
      expect(GrowthRules.isBuilt(again, id), isTrue);
      expect(income(again), greaterThan(income(after)));
    }
  });

  test('the Dreamloom takes the three halls and keeps all they did', () {
    var g = finished(60);
    for (final d in [Landmarks.hall1, Landmarks.hall2, Landmarks.hall3]) {
      g = merged(g, d);
      for (var i = 0; i < g.looms.length; i++) {
        g = g.withLoom(i, g.looms[i].copyWith(level: Balance.maxLevel));
      }
    }
    final before = income(g);
    final after = merged(g, Landmarks.great);
    expect(LandmarkRules.gone(after, 'hall_1'), isTrue);
    expect(income(after), greaterThan(before));
    expect(LandmarkRules.levelCost(after, Landmarks.hall1), isNull);
    expect(LandmarkRules.presentReady(after, Landmarks.hall1, t0), isFalse);
    expect(LandmarkRules.shown(after, Landmarks.hall1), isFalse);
  });

  test('a spring that grows makes more moonlight, to its last level', () {
    var g = merged(finished(34), Landmarks.spring);
    var rate = Pipeline.wellRate(g);
    var cost = 0.0;
    while (LandmarkRules.levelCost(g, Landmarks.spring) != null) {
      final c = LandmarkRules.levelCost(g, Landmarks.spring)!;
      expect(c, greaterThan(cost));
      cost = c;
      g = LandmarkRules.raised(g, Landmarks.spring);
      expect(Pipeline.wellRate(g), greaterThan(rate));
      rate = Pipeline.wellRate(g);
      expect(rate.isFinite, isTrue);
    }
    expect(LandmarkRules.stateOf(g, 'spring')!.level, Landmarks.maxLevel);
  });

  test('its present comes every four hours, whatever the clock does', () {
    for (final d in Landmarks.all) {
      var g = finished(60);
      g = g.copyWith(
        growth: g.growth.copyWith(
          landmarks: [LandmarkState(id: d.id, nextMs: 0)],
        ),
      );
      expect(LandmarkRules.presentReady(g, d, t0), isTrue);
      final got = LandmarkRules.take(g, d, t0);
      expect(got, isNot(g), reason: d.id);
      expect(LandmarkRules.presentReady(got, d, t0), isFalse);
      expect(LandmarkRules.take(got, d, t0), same(got));
      final later = t0.add(const Duration(hours: 4));
      expect(LandmarkRules.presentReady(got, d, later), isTrue);
      // A clock set back a day never locks it.
      final back = t0.subtract(const Duration(days: 1));
      expect(LandmarkRules.presentReady(got, d, back), isTrue);
    }
  });

  test('not before its parts are finished, paid for and a builder is free', () {
    const d = Landmarks.hall1;
    final g = finished(30);
    var some = g;
    for (var i = 1; i < g.looms.length; i++) {
      some = some.withLoom(i, some.looms[i].copyWith(level: 299));
    }
    expect(LandmarkRules.ready(some, d), isFalse);
    expect(LandmarkRules.merge(some, d, t0), same(some));
    final poor = g.copyWith(dreamlight: 0);
    expect(LandmarkRules.ready(poor, d), isTrue);
    expect(LandmarkRules.canMerge(poor, d), isFalse);
    final early = g.copyWith(growth: g.growth.copyWith(town: 29.5));
    expect(LandmarkRules.shown(early, d), isFalse);
  });

  test('it survives a save, and odd saves never break it', () {
    var g = merged(finished(34), Landmarks.hall1);
    g = merged(g, Landmarks.spring);
    final back = GameState.fromJson(g.toJson());
    expect(back.growth.landmarks, g.growth.landmarks);
    expect(back.growth.again, g.growth.again);
    expect(back.looms, g.looms);
    expect(income(back), closeTo(income(g), income(g) * 1e-9));
    for (final odd in <Object?>[
      null,
      7,
      <String, Object?>{},
      {'id': 'nowhere'},
    ]) {
      expect(LandmarkState.fromJson(odd), isNull);
    }
    final wild = LandmarkState.fromJson({
      'id': 'spring',
      'level': 9999,
      'parts': 'x',
      'nextMs': 'y',
    })!;
    expect(wild.level, Landmarks.maxLevel);
    expect(wild.parts, isEmpty);
  });

  test('a request is sized on what the town can really feed its looms', () {
    var g = finished(40);
    g = LandmarkRules.finish(g, Landmarks.hall1, '', 0);
    for (var i = 0; i < g.looms.length; i++) {
      g = g.withLoom(i, g.looms[i].copyWith(level: 300, hasHelper: true));
    }
    final c = CommissionRules.generate(
      g,
      1,
      loom: 0,
      kind: CommissionKind.produce,
    )!;
    final could =
        Economy.loomRate(g, 0, boosted: false) * Commissions.produceMinutes;
    expect(
      Pipeline.flow(g, automatedOnly: false),
      lessThan(Pipeline.loomsCapacity(g)),
    );
    expect(c.target, lessThan(could * 60 * Commissions.produceRateFactor));
    expect(c.target, greaterThan(0));
  });

  test('a town with a landmark loads as it was saved', () {
    for (final d in Landmarks.all) {
      final whole = decodeSave(encodeSave(finished(d.level)));
      final g = merged(whole, d);
      final back = decodeSave(encodeSave(g));
      // The first loom's empty plot is no damaged save: nothing is put on it.
      expect(
        [for (final l in back.looms) l.level],
        [for (final l in g.looms) l.level],
        reason: d.id,
      );
      expect(encodeSave(back), encodeSave(g), reason: d.id);
    }
  });

  test('a show that is over or still on is paid when its place merges', () {
    final d = Landmarks.byId['carnival']!;
    final whole = finished(d.level).copyWith(dreamlight: 0);
    final ms = t0.millisecondsSinceEpoch;
    for (final left in [-5000, 60000]) {
      final on = whole.copyWith(
        venues: whole.venues.withVenue(
          'theater',
          whole.venues
              .venue('theater')
              .copyWith(startMs: ms - 1000000, endMs: ms + left),
        ),
      );
      final g = merged(on, d);
      expect(g.dreamlight, greaterThan(0), reason: '$left');
      expect(g.venues.shows, whole.venues.shows + 1);
      // The plot is free for a new one, with nothing on.
      expect(g.venues.venue('theater').level, 0);
      expect(g.venues.venue('theater').playing, isFalse);
    }
    // Nothing on, nothing paid.
    expect(merged(whole, d).venues.shows, whole.venues.shows);
  });
}

int? _flow(String id) => id == 'well' || id == 'post' ? 1 : null;
