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

    // What 1.9 keeps field by field is in save_service_test ("into 1.9").
    test('$name: loads into a town that plays on', () {
      final s = decodeSave(text);
      expect(s.growth.level, greaterThan(1));
      expect(s.islands == const IslandsState(), before);
      if (!before) expect(s.islands.visited, isNotEmpty);
      expect(s.testSkipDays, 0);
      // What this version writes loads the same again.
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
