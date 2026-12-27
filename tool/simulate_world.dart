// Usage: dart run tool/simulate_world.dart [days] [--check]
// The whole game with its islands, for a regular and a casual player.
// --saves=DIR writes each player's game on the last day (save fixtures).
// --ads adds a player who takes every offer for an ad.
// --tune=income:1.2,sea_income:0.9 tries remote values (Tuning).
// --check fails when the pacing misses its targets (DECISIONS.md).

import 'dart:convert';
import 'dart:io';

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/tuning.dart';

import 'long_sim.dart';
import 'world_sim.dart';

void main(List<String> args) {
  final days = int.tryParse(args.firstOrNull ?? '') ?? 180;
  Tuning.apply({
    for (final a in args.where((a) => a.startsWith('--tune=')))
      for (final [k, v] in a.substring(7).split(',').map((p) => p.split(':')))
        k: double.parse(v),
  });
  final wrong = <String>[];
  for (final p in [
    PlayerProfile.active,
    PlayerProfile.casual,
    if (args.contains('--ads')) PlayerProfile.watcher,
  ]) {
    final sw = Stopwatch()..start();
    final sim = WorldSimulator(p);
    final r = sim.run(days: days);
    stdout.writeln('== ${p.name} (${sw.elapsed.inSeconds} s)');
    if (p.ads) {
      stdout.writeln(
        'ads a day: ${(sim.watched / days).toStringAsFixed(1)}, '
        'strips: ${sim.watchedKinds}',
      );
    }
    final dir = args
        .where((a) => a.startsWith('--saves='))
        .map((a) => a.substring(8))
        .firstOrNull;
    if (dir != null) {
      File('$dir/${p.name}_$days.json')
          .writeAsStringSync(jsonEncode(r.days.last.s.toJson()));
    }
    var quiet = 0;
    var longest = 0;
    var longestLate = 0;
    final quietDays = <int>[];
    // Missions left unfinished at the end of their week, by month.
    final left = <String>[];
    var chests = 0;
    var seen = <IslandId>{};
    var moons = 0;
    for (final d in r.days) {
      final fresh = d.sessions.any(WorldSimulator.isNew);
      quiet = fresh ? 0 : quiet + 1;
      if (!fresh) quietDays.add(d.day);
      if (quiet > longest && d.day <= 100) longest = quiet;
      if (quiet > longestLate) longestLate = quiet;
      if (d.day > 1) {
        final a = r.days[d.day - 2].s.missions;
        if (d.s.missions.week != a.week) {
          final open = [
            for (final m in a.weekly)
              if (!m.claimed) m.templateId,
          ];
          if (a.weekly.length - open.length >= 5) chests++;
          left.add('${d.day}:${open.join('+')}');
        }
      }
      final v = d.s.islands.visited;
      for (final id in v.difference(seen)) {
        stdout.writeln('day ${d.day}: ${id.name} opens');
      }
      seen = v;
      if (d.day % 10 == 0 || d.day == 1) {
        final s = d.s;
        final i = s.islands;
        final news = <String, int>{};
        for (final x in r.days.sublist(d.day == 1 ? 0 : d.day - 10, d.day)) {
          for (final y in x.sessions) {
            for (final u in y.unlocks) {
              news[u] = (news[u] ?? 0) + 1;
            }
          }
        }
        stdout.writeln(
          'day ${d.day}: dawns ${s.dawnCount} stones '
          '${s.moonstones.toDouble().toStringAsExponential(1)} (+${s.dawnCount - moons}) '
          'tree ${s.skills.length} shards ${s.shards} stars ${s.stars} '
          'ach ${s.claimedAchievements.length} rare ${s.collection.length} '
          '| sea ${i.sea.reached}/${i.sea.records} dreams ${i.sea.dreams.length} '
          '| garden ${i.garden.known.length} kinds sky ${i.garden.placed.length} '
          '| dunes ${i.dunes.opened.length} awake ${i.dunes.awake}\n'
          '    ${news.entries.map((e) => '${e.key} ${e.value}').join(', ')}',
        );
        moons = s.dawnCount;
      }
      // The numbers stay finite and below their cap.
      if (!d.s.dreamlight.isFinite || d.s.dreamlight >= 1e300) {
        wrong.add('${p.name}: dreamlight ran away on day ${d.day}');
        break;
      }
    }
    int first(IslandId id) => r.days
        .firstWhere(
          (d) => d.s.islands.visited.contains(id),
          orElse: () => r.days.last,
        )
        .day;
    stdout.writeln('weekly chests: $chests of ${left.length}, left: $left');
    final tree = r.days.where((d) => d.s.skills.length >= 38).firstOrNull;
    stdout.writeln('Moon Tree full: day ${tree?.day}');
    stdout.writeln('days with nothing new: ${quietDays.length} $quietDays');
    void check(bool ok, String what) {
      if (!ok) wrong.add('${p.name}: $what');
    }

    final sessions = [
      for (final x in r.sessions)
        if (x.day > 1 && x.day <= 60) x,
    ];
    final dull = sessions.where((x) => !WorldSimulator.isNew(x)).length;
    stdout.writeln(
      'sessions of days 2-60 with nothing new: $dull of ${sessions.length}',
    );
    check(
      first(IslandId.sleepsea) <= 7,
      'the Sleepsea opens in the first week',
    );
    if (days >= 60) {
      check(first(IslandId.stargarden) <= 24, 'the Stargarden by day 24');
      check(first(IslandId.dunes) <= 50, 'the Dunes by day 50');
    }
    check(longest <= 2, 'at most two quiet days in a row, was $longest');
    // By then most is found; wishes, records, sleepers and star looms go
    // on, but this count leaves those small steps out. Four since a full
    // day away counts (1.8): more is found sooner.
    check(
      longestLate <= 4,
      'at most four quiet days in a row after day 100, was $longestLate',
    );
    check(
      quietDays.where((d) => d <= 100).length <= 10,
      'something new on at least 90 of the first 100 days',
    );
    check(
      r.days.last.s.dawnCount > r.days[r.days.length * 2 ~/ 3].s.dawnCount,
      'Dawns go on to the end',
    );
    if (days >= 90) check(chests >= left.length * 0.8, 'weekly chests open');
    if (days >= 180) check(tree != null, 'the Moon Tree can be filled');
  }
  if (wrong.isEmpty) {
    stdout.writeln('all pacing targets met');
    return;
  }
  wrong.forEach(stdout.writeln);
  if (args.contains('--check')) exitCode = 1;
}
