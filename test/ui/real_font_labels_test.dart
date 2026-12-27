import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// Text that must stay whole at big font sizes, measured with the real
/// Baloo 2 font (the test font's square glyphs are much wider).
void main() {
  setUpAll(() async {
    final loader = FontLoader('Baloo2')
      ..addFont(rootBundle.load('assets/fonts/Baloo2.ttf'));
    await loader.load();
  });

  GameState huge() => Engine.addBoost(
    quietGame(dreamlight: 9.87e299)
        .copyWith(stars: 987654321, totalEarned: 1e300),
    appStart,
    5,
  );

  for (final width in [320.0, 412.0]) {
    testWidgets('labels stay whole at 2x text, $width dp wide', (tester) async {
      // No ellipsis on the dreamlight count, no "Upgrade/s" in the nav
      // bar, no "x10/0" in the buy toggle.
      final h = AppHarness(save: huge(), cardMore: true);
      await h.pump(tester, width: width, height: 640, textScale: 2);
      RenderParagraph para(Finder f) => tester.renderObject<RenderParagraph>(
        find.descendant(of: f, matching: find.byType(RichText)).first,
      );
      for (final key in ['dreamlight', 'income', 'stars']) {
        final p = para(find.byKey(Key(key)));
        expect(p.didExceedMaxLines, isFalse, reason: key);
        expect(p.text.toPlainText(), isNot(contains('…')), reason: key);
      }
      double lines(String text) {
        final f = find.text(text).last;
        final p = tester.renderObject<RenderParagraph>(f);
        return p.size.height /
            p.getFullHeightForCaret(const TextPosition(offset: 0));
      }

      for (final label in ['Town', 'Build', 'Upgrades', 'Helpers', 'Shop']) {
        expect(lines(label), lessThan(1.5), reason: label);
      }
      // The x1 / x10 / Max buttons on a station card.
      await h.openCard(tester, 'loom_0');
      await h.settle(tester);
      for (final label in ['x1', 'x10']) {
        expect(lines(label), lessThan(1.5), reason: label);
      }
      final max = find.textContaining(RegExp(r'^Max')).last;
      final p = tester.renderObject<RenderParagraph>(max);
      expect(p.didExceedMaxLines, isFalse);
    });
  }
}
