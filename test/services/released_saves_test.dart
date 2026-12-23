import 'dart:convert';
import 'dart:io';

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/engine/islands.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA, 1.6 quality bar: saves from every version since 1.3 load with
/// nothing lost. Each file is a town played and written by that version's
/// own code (tags test-build-1.3, -1.4 and -1.5): a casual player on day 2
/// and an active one on day 45; for 1.6 a casual one on day 8 and an active
/// one on day 60 (tool/simulate_world.dart 60 --saves=DIR), on the islands. SAVES_DIR points the test at more of them.
void main() {
  final dir = Directory(
    Platform.environment['SAVES_DIR'] ?? 'test/fixtures/saves/released',
  );
  final files = [
    for (final f in dir.listSync().whereType<File>())
      if (f.path.endsWith('.json')) f,
  ]..sort((a, b) => a.path.compareTo(b.path));

  test('there are saves to check', () => expect(files, isNotEmpty));

  for (final f in files) {
    final name = f.uri.pathSegments.last;
    final text = f.readAsStringSync();
    final before = RegExp(r'^s1\.[345]_').hasMatch(name);

    test('$name: every field reads back the same', () {
      final raw = jsonDecode(text) as Map<String, Object?>;
      // Loading clears the times of a study that is not running.
      final research = raw['research']! as Map<String, Object?>;
      if (research['activeId'] == null) {
        research
          ..['startMs'] = 0
          ..['endMs'] = 0;
      }
      final lost = <String>[];
      void same(Object? was, Object? now, String path) {
        if (was is Map && now is Map) {
          for (final k in was.keys) {
            now.containsKey(k)
                ? same(was[k], now[k], '$path.$k')
                : lost.add('$path.$k');
          }
        } else if (was is List && now is List && was.length == now.length) {
          for (var i = 0; i < was.length; i++) {
            same(was[i], now[i], '$path[$i]');
          }
        } else if (jsonEncode(was) != jsonEncode(now)) {
          lost.add('$path: $was -> $now');
        }
      }

      final s = decodeSave(text);
      same(raw, jsonDecode(jsonEncode(s.toJson())), name);
      expect(lost, isEmpty);
      expect(s.islands == const IslandsState(), before);
      if (!before) expect(s.islands.visited, isNotEmpty);
      expect(s.testSkipDays, 0);
      // What 1.6 writes loads the same again.
      expect(encodeSave(decodeSave(encodeSave(s))), encodeSave(s));
    });

    testWidgets('$name: the game opens, the islands where they were', (
      tester,
    ) async {
      Islands.previewUnbuilt = true;
      addTearDown(() => Islands.previewUnbuilt = false);
      final s = decodeSave(text);
      final h = AppHarness(save: s, asIs: true);
      h.clock.set(
        DateTime.fromMillisecondsSinceEpoch(s.lastSeenMs)
            .add(const Duration(hours: 3)),
      );
      await h.pump(tester);
      await h.settle(tester, frames: 10);
      expect(tester.takeException(), isNull);
      expect(h.game.dawnCount, s.dawnCount);
      expect(h.game.stars, greaterThanOrEqualTo(s.stars));
      expect(IslandRules.wreckShows(h.game, h.c.now), before);
      expect(IslandRules.buttonShows(h.game), !before);
      expect(h.game.islands.visited, s.islands.visited);
    });
  }
}
