import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/config/balance.dart';

import 'dart:convert';
import 'dart:io';

import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/save_service.dart';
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

    // 1.9: the town is never wiped any more. Real saves of older versions,
    // written by their own code.
    group('into 1.9:', () {
      GameState old(String file) => GameState.fromJson(
        jsonDecode(File(file).readAsStringSync()) as Map<String, Object?>,
      );
      final files = [
        'test/fixtures/saves/save_v3.json',
        'test/fixtures/saves/save_v3_1_3.json',
        'test/fixtures/saves/save_v3_1_4_1.json',
        for (final f in Directory('test/fixtures/saves/released').listSync())
          f.path,
      ]..sort();
      for (final file in files) {
        final name = file.split('/').last;
        test('$name keeps what the player has', () {
          final was = old(file);
          final s = decodeSave(File(file).readAsStringSync());
          expect(s.schemaVersion, currentSchemaVersion);
          // Buildings stand, helpers stay, places stay open.
          for (var i = 0; i < 8; i++) {
            if (was.looms[i].owned) {
              expect(s.looms[i].owned, isTrue, reason: 'loom $i');
            }
            if (was.looms[i].hasHelper) {
              expect(s.looms[i].hasHelper, isTrue, reason: 'helper $i');
            }
          }
          expect(s.unlocked, containsAll(was.unlocked));
          for (final e in was.venues.venues.entries) {
            expect(s.venues.venue(e.key).level, greaterThan(0), reason: e.key);
          }
          // What was collected or bought.
          expect(s.cards, was.cards);
          expect(s.collection, was.collection);
          expect(s.skills, was.skills);
          expect(s.shards, was.shards);
          expect(s.goldenLoom, was.goldenLoom);
          expect(s.removeAds, was.removeAds);
          expect(s.islands.toJson(), was.islands.toJson());
          expect(s.companions.toJson(), was.companions.toJson());
          expect(s.stars, was.stars + Balance.startGems);
          expect(s.settings.toJson(), was.settings.toJson());
          expect(s.stats.townBestOwned, was.stats.townBestOwned);
          if (was.moonstones > 0) expect(s.moonstones, greaterThan(0));
          // A town that works: it earns, and has things to buy.
          expect(s.growth.letter, isTrue);
          expect(s.growth.level, inInclusiveRange(1, 40));
          expect(s.growth.builders, inInclusiveRange(2, 3));
          expect(Economy.potentialIncome(s, boosted: false), greaterThan(0));
          final again = decodeSave(encodeSave(s));
          expect(jsonEncode(again.toJson()), jsonEncode(s.toJson()));
          final now = DateTime.fromMillisecondsSinceEpoch(s.lastSeenMs);
          var g = s;
          for (var i = 0; i < 1200; i++) {
            g = Engine.tick(
              g,
              1,
              now.add(Duration(seconds: i)),
              const FixedRandomSource(0.9),
            );
          }
          expect(g.dreamlight, greaterThan(s.dreamlight));
          expect(GoalRules.current(g), isNotNull);
        });
      }

      test('no loom is left without a helper that nobody could pay', () {
        // Eight looms before the first Dawn, the last one just built.
        final json = jsonDecode(
          File('test/fixtures/saves/save_v3.json').readAsStringSync(),
        ) as Map<String, Object?>;
        final was = GameState.fromJson(json);
        final s = decodeSave(
          jsonEncode({
            ...was
                .copyWith(
                  dawnCount: 0,
                  town: 0,
                  tutorialStep: GameState.tutorialDone,
                  looms: [
                    for (var i = 0; i < 8; i++)
                      LoomState(level: 30 - 4 * i, hasHelper: i < 2),
                  ],
                )
                .toJson(),
            'schemaVersion': 3,
          }),
        );
        final income = Economy.potentialIncome(s, boosted: false);
        for (var i = 0; i < 8; i++) {
          expect(s.looms[i].owned, isTrue);
          if (s.looms[i].hasHelper) continue;
          expect(
            Economy.helperCostFor(s, i),
            lessThan(income * 600),
            reason: 'loom $i',
          );
        }
        // The town makes what its Town Level and prices count on.
        expect(Pipeline.flow(s, automatedOnly: true), greaterThan(0));
        expect(s.looms.last.hasHelper, isTrue);
      });

      test('a longer past gives a higher Town Level', () {
        int level(String f) => decodeSave(
          File('test/fixtures/saves/released/$f').readAsStringSync(),
        ).growth.level;
        expect(
          level('s1.5_active_45.json'),
          greaterThan(level('s1.5_casual_2.json')),
        );
      });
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
      expect(s.moonstones, 9); // on the scale of 1.9
      expect(s.invite.myCode, 'DREAM-ABCD');
      expect(s.settings.music, isFalse);
      expect(s.stats.taps, 321);
    });

    test('from v2: every loom and hire stays, and progress opens the town', () {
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
        final now = decodeSave(
          File('test/fixtures/saves/$name').readAsStringSync(),
        );
        for (final (i, l) in old.looms.indexed) {
          if (l.owned) expect(now.looms[i].owned, isTrue, reason: '$name $i');
          if (l.hasHelper) {
            expect(now.looms[i].hasHelper, isTrue, reason: '$name $i');
          }
        }
        if (old.looms.any((l) => l.hasHelper)) {
          expect(now.well.keeper, isTrue, reason: name);
          expect(now.post.keeper, isTrue, reason: name);
        }
        expect(now.stats.woven, old.totalEarned, reason: name);
        expect(Pipeline.postOpen(now), old.totalEarned > 0, reason: name);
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
