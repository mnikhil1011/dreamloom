import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/ui/screens/diary_sheet.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';

void main() {
  for (final (w, height, text) in [(360.0, 800.0, 1.0), (320.0, 568.0, 2.0)]) {
    testWidgets('a new page after the night, ${w.round()} at $text', (
      tester,
    ) async {
      await tester.runAsync(loadFonts);
      final h = AppHarness(save: quietGame());
      await h.pump(tester, width: w, height: height, textScale: text);
      final g = h.game;
      h.c.debugSetGame(
        g
            .withLoom(0, g.looms[0].copyWith(level: 20, hasHelper: true))
            .withStation(StationId.well, g.well.copyWith(keeper: true))
            .withStation(
              StationId.post,
              g.post.copyWith(level: 1, keeper: true),
            ),
      );
      await h.c.onPause();
      h.clock.advance(const Duration(hours: 26));
      h.c.onResume();
      h.c.dismissChest();
      await h.settle(tester);
      expect(find.byKey(const Key('diary-page')), findsNothing);
      await h.c.collectWelcomeBack(doubled: false);
      await h.settle(tester);
      expect(find.byKey(const Key('diary-page')), findsNothing);
      await h.playSteps(tester);
      expect(find.byKey(const Key('diary-page')), findsOneWidget);
      expect(find.text('Pip had a dream'), findsOneWidget);
      expect(DiaryRules.pages(h.game), 1);
      expect(tester.takeException(), isNull);
      await capture(tester, const Key('screen'), 'diary_${w.round()}');
      await tester.ensureVisible(find.byKey(const Key('diary-close')));
      await h.settle(tester);
      await tester.tap(find.byKey(const Key('diary-close')));
      await h.settle(tester);
      expect(find.byKey(const Key('diary-page')), findsNothing);
      h.c.closeDiary();
      h.c.debugSetGame(
        h.game.copyWith(venues: h.game.venues.copyWith(diary: 5)),
      );
      showGameSheet<void>(
        tester.element(find.byKey(const Key('nav')).first),
        (_) => const DiarySheet(),
      );
      await h.settle(tester);
      expect(find.byKey(const Key('diary-sheet')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(tester, const Key('screen'), 'diaries_${w.round()}');
    });
  }
}
