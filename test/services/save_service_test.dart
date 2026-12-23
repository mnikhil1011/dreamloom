import 'dart:convert';
import 'dart:io';

import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:dreamloom/config/dawn_ranks.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  late Directory dir;
  late FileSaveService service;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('dreamloom_save_test');
    service = FileSaveService(() async => dir);
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  File file(String suffix) => File('${dir.path}/save.json$suffix');

  GameState sample(double dreamlight) => gameWithLooms(
    level: 7,
    helpers: true,
  ).copyWith(dreamlight: dreamlight, stars: 12, grantedTokens: {'t1'});

  group('FileSaveService', () {
    test('a new player has no save', () async {
      final r = await service.load();
      expect(r.state, isNull);
      expect(r.source, SaveSource.none);
      expect(r.errors, isEmpty);
    });

    test('round trip with no loss', () async {
      final s = sample(42.5);
      await service.save(s);
      final r = await service.load();
      expect(r.source, SaveSource.main);
      expect(jsonEncode(r.state!.toJson()), jsonEncode(s.toJson()));
    });

    test('the previous good save is kept as a backup', () async {
      await service.save(sample(1));
      await service.save(sample(2));
      expect(await file('').exists(), isTrue);
      expect(await file('.bak').exists(), isTrue);
      expect(await file('.tmp').exists(), isFalse);
      final bak = decodeSave(await file('.bak').readAsString());
      expect(bak.dreamlight, 1);
      expect((await service.load()).state!.dreamlight, 2);
    });

    test(
      'a corrupt main file falls back to the backup and reports it',
      () async {
        await service.save(sample(1));
        await service.save(sample(2));
        await file('').writeAsString('{"looms": [ truncated');
        final r = await service.load();
        expect(r.source, SaveSource.backup);
        expect(r.state!.dreamlight, 1);
        expect(r.errors, hasLength(1));
        expect(r.errors.single, isA<SaveCorruptError>());
      },
    );

    test('a crash between the renames still loads the temp file', () async {
      await service.save(sample(1));
      // Simulate: temp written, main moved to backup, then the app died.
      await file('').rename(file('.bak').path);
      await file('.tmp').writeAsString(encodeSave(sample(3)));
      final r = await service.load();
      expect(r.source, SaveSource.temp);
      expect(r.state!.dreamlight, 3);
    });

    test('an empty main file falls back too', () async {
      await service.save(sample(1));
      await service.save(sample(2));
      await file('').writeAsString('');
      final r = await service.load();
      expect(r.state!.dreamlight, 1);
    });

    test('valid JSON that is not an object is rejected', () async {
      await file('').writeAsString('[1,2,3]');
      final r = await service.load();
      expect(r.state, isNull);
      expect(r.errors, hasLength(1));
    });

    test('every file corrupt: start fresh and report all', () async {
      await file('').writeAsString('x');
      await file('.bak').writeAsString('y');
      final r = await service.load();
      expect(r.state, isNull);
      expect(r.errors, hasLength(2));
    });

    test('many quick saves never interleave', () async {
      final futures = [
        for (var i = 0; i < 50; i++) service.save(sample(i * 1.0)),
      ];
      await Future.wait(futures);
      final r = await service.load();
      expect(r.state!.dreamlight, 49);
    });

    test('a failed write is reported and later saves still work', () async {
      final bad = FileSaveService(
        () async => File('${dir.path}/blocker').parent,
      );
      // Put a directory where the temp file should go so the write fails.
      await Directory('${dir.path}/save.json.tmp').create();
      await expectLater(
        bad.save(sample(1)),
        throwsA(isA<FileSystemException>()),
      );
      await Directory('${dir.path}/save.json.tmp').delete();
      await bad.save(sample(2));
      expect((await bad.load()).state!.dreamlight, 2);
    });

    test('deleteAll removes every file', () async {
      await service.save(sample(1));
      await service.save(sample(2));
      await service.deleteAll();
      expect((await service.load()).state, isNull);
      expect(dir.listSync(), isEmpty);
    });

    test('creates the folder if missing', () async {
      final nested = FileSaveService(
        () async => Directory('${dir.path}/a/b/c'),
      );
      await nested.save(sample(5));
      expect((await nested.load()).state!.dreamlight, 5);
    });
  });

  group('migrations', () {
    test('every old schema version migrates', () async {
      final fixtures = Directory('test/fixtures/saves')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList();
      final versions = <int>{};
      for (final f in fixtures) {
        final v = int.parse(
          RegExp(r'save_v(\d+)').firstMatch(f.path)!.group(1)!,
        );
        versions.add(v);
        final state = decodeSave(await f.readAsString());
        expect(state.schemaVersion, currentSchemaVersion, reason: f.path);
        expect(state.looms.length, 8, reason: f.path);
        // A migrated save must survive a further round trip.
        final again = decodeSave(encodeSave(state));
        expect(jsonEncode(again.toJson()), jsonEncode(state.toJson()));
      }
      // One fixture for every version from 0 to the current one.
      expect(versions, {for (var v = 0; v <= currentSchemaVersion; v++) v});
    });

    test('a 1.3 save loads into 1.4 with its progress intact', () async {
      final raw = jsonDecode(
        await File('test/fixtures/saves/save_v3_1_3.json').readAsString(),
      ) as Map<String, Object?>;
      final s = decodeSave(jsonEncode(raw));
      expect(s.schemaVersion, currentSchemaVersion);
      final looms = raw['looms']! as List<Object?>;
      for (var i = 0; i < 8; i++) {
        final l = looms[i]! as Map<String, Object?>;
        expect(s.looms[i].level, l['level'], reason: 'loom $i');
        expect(s.looms[i].hasHelper, l['hasHelper'], reason: 'loom $i');
        // New in 1.4, absent from the old save: no taps waiting.
        expect(s.looms[i].queued, 0);
      }
      expect(s.looms[0].level, 130);
      expect(s.well.level, 55);
      expect(s.post.level, 45);
      expect(s.well.queued, 0);
      expect(s.dreamlight, raw['dreamlight']);
      expect(s.totalEarned, raw['totalEarned']);
      expect(s.unlocked, containsAll(raw['unlocked']! as List<Object?>));
      // The new "Show goal chips" setting defaults to on.
      expect(s.settings.goalChips, isTrue);
      // The levels already earned show as building looks (well 55: the
      // fourth, the Moon Fountain).
      expect(Tiers.of(s.well.level), 4);
      expect(
        jsonEncode(decodeSave(encodeSave(s)).toJson()),
        jsonEncode(s.toJson()),
      );
    });

    test('v0 (no schemaVersion) keeps its progress', () async {
      final s = decodeSave(
        await File('test/fixtures/saves/save_v0.json').readAsString(),
      );
      expect(s.looms[0].level, 12);
      expect(s.looms[0].hasHelper, isTrue);
      expect(s.looms[1].level, 3);
      expect(s.dreamlight, 1234.5);
      expect(s.removeAds, isTrue);
      expect(s.grantedTokens, {'tok-a'});
    });

    test('v1 keeps every field', () async {
      final s = decodeSave(
        await File('test/fixtures/saves/save_v1.json').readAsString(),
      );
      expect(s.goldenLoom, isTrue);
      expect(s.moonstones, 11);
      expect(s.invite.myCode, 'DREAM-ABCD');
      expect(s.settings.music, isFalse);
      expect(s.stats.taps, 321);
    });

    test('a 1.4.1 save loads into 1.5 with its progress intact', () async {
      // Six days of an active player, written by the 1.4.1 code.
      final raw = jsonDecode(
        await File('test/fixtures/saves/save_v3_1_4_1.json').readAsString(),
      ) as Map<String, Object?>;
      final s = decodeSave(jsonEncode(raw));
      final now = s.toJson();
      // Every field 1.4.1 wrote reads back the same; 1.5 only adds.
      void same(Object? was, Object? isNow, String path) {
        if (was is Map && isNow is Map) {
          for (final k in was.keys) {
            expect(isNow.containsKey(k), isTrue, reason: '$path.$k');
            same(was[k], isNow[k], '$path.$k');
          }
        } else if (was is List && isNow is List) {
          expect(isNow.length, was.length, reason: path);
          for (var i = 0; i < was.length; i++) {
            same(was[i], isNow[i], '$path[$i]');
          }
        } else {
          expect(jsonEncode(isNow), jsonEncode(was), reason: path);
        }
      }

      // No study was running; loading clears the last one's old times
      // (1.4.1 did the same).
      final research = raw['research']! as Map<String, Object?>;
      expect(research['activeId'], isNull);
      research
        ..['startMs'] = 0
        ..['endMs'] = 0;
      same(raw, now, 'save');
      expect(s.settings.music, isFalse);
      expect(s.settings.goalChips, isFalse);
      expect(s.settings.scientific, isTrue);
      expect(s.settings.anyNotifications, isFalse);
      expect(s.settings.language, isEmpty);
      // The Dawns already done count for the new Dawn rank.
      expect(DawnRanks.rank(s.dawnCount), greaterThan(0));
      expect(s.moonRanks, isEmpty);
      // The next chest goes on with the old streak.
      final next = Engine.claimChest(
        s,
        DateTime.fromMillisecondsSinceEpoch(s.lastSeenMs)
            .add(const Duration(days: 1)),
      );
      expect(next.stats.chestRun, s.chestStreak + 1);
    });

    test('v2 to v3: nobody loses income, and progress opens the town', () {
      for (final name in ['save_v0.json', 'save_v1.json', 'save_v2.json']) {
        final raw = jsonDecode(
          File('test/fixtures/saves/$name').readAsStringSync(),
        ) as Map<String, Object?>;
        // The v2 state as the old game read it: helper looms' rates.
        var v2 = raw;
        while (((v2['schemaVersion'] as num?) ?? 0) < 2) {
          v2 = saveMigrations[((v2['schemaVersion'] as num?) ?? 0).toInt()]!(
            v2,
          );
        }
        final old = GameState.fromJson(v2);
        var oldIncome = 0.0;
        for (var i = 0; i < old.looms.length; i++) {
          if (old.looms[i].hasHelper) {
            oldIncome += Economy.loomRate(old, i, boosted: false);
          }
        }
        final now = decodeSave(
          File('test/fixtures/saves/$name').readAsStringSync(),
        );
        expect(
          Economy.automatedIncome(now, boosted: false),
          greaterThanOrEqualTo(oldIncome * (1 - 1e-9)),
          reason: name,
        );
        if (old.looms.any((l) => l.hasHelper)) {
          expect(now.well.keeper, isTrue, reason: name);
          expect(now.post.keeper, isTrue, reason: name);
        }
        expect(now.stats.woven, old.totalEarned, reason: name);
        expect(Pipeline.postOpen(now), old.totalEarned > 0, reason: name);
        // With every loom worked by hand too: the well and Post keep up.
        if (old.totalEarned > 0) {
          var all = 0.0;
          for (var i = 0; i < old.looms.length; i++) {
            if (old.looms[i].owned) {
              all += Economy.loomRate(old, i, boosted: false);
            }
          }
          expect(
            Economy.potentialIncome(now, boosted: false),
            greaterThanOrEqualTo(all * (1 - 1e-9)),
            reason: name,
          );
        }
      }
    });

    test('v2 to v3 of a brand-new save gives a fresh town', () {
      final s = decodeSave(jsonEncode({'schemaVersion': 2}));
      expect(s.well.level, greaterThanOrEqualTo(1));
      expect(s.post.keeper, isFalse);
      expect(s.unlocked, containsAll(['well', 'loom']));
    });

    test('there is a migration for every version below current', () {
      for (var v = 0; v < currentSchemaVersion; v++) {
        expect(saveMigrations.containsKey(v), isTrue, reason: 'v$v');
      }
    });

    test('a save from a newer build loads as-is', () {
      final s = decodeSave(jsonEncode({'schemaVersion': 99, 'stars': 7}));
      expect(s.stars, 7);
    });

    test('a missing migration step is an error', () {
      expect(
        () => migrateSave({'schemaVersion': -5}),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('MemorySaveService', () {
    test('round trip and delete', () async {
      final m = MemorySaveService();
      expect((await m.load()).state, isNull);
      await m.save(Engine.skipTutorial(freshGame(), t0));
      expect(m.saves, 1);
      expect((await m.load()).state, isNotNull);
      await m.deleteAll();
      expect((await m.load()).state, isNull);
    });
  });
}
