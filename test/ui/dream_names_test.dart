import 'dart:async';

import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/ui/screens/collections_sheet.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// QA (1.5, 18 new rare dreams): with large text on a small phone, long
/// dream names were cut: "The lighthouse…".
void main() {
  setUpAll(() async {
    final loader = FontLoader('Baloo2')
      ..addFont(rootBundle.load('assets/fonts/Baloo2.ttf'));
    await loader.load();
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('every rare dream shows its whole name, text x$scale', (
      tester,
    ) async {
      final h = AppHarness(
        save: quietGame().copyWith(
          collection: {for (final d in Collections.allDreams) d.id},
        ),
      );
      await h.pump(tester, width: 320, height: 570, textScale: scale);
      unawaited(
        showGameSheet<void>(
          tester.element(find.byTooltip('Journal')),
          (_) => const CollectionsSheet(),
        ),
      );
      await h.settle(tester);
      final cut = <String>[];
      for (final d in Collections.allDreams) {
        await h.scrollTo(tester, find.byKey(Key('dream-${d.id}')));
        final p = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(Key('dream-${d.id}')),
            matching: find.byType(RichText),
          ),
        );
        if (p.didExceedMaxLines) cut.add(d.name);
      }
      expect(cut, isEmpty);
    });
  }
}
