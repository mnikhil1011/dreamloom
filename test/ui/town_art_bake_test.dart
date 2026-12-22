import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/ui/town/town_art.dart';
import 'package:dreamloom/ui/town/town_painter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// Baking the town art: a town switch rebakes without a blank frame, and
/// an image that was freed is never drawn.
void main() {
  TownPainter painter(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((p) => p.painter)
      .whereType<TownPainter>()
      .single;

  testWidgets('art a scene still shows is never freed under it', (
    tester,
  ) async {
    TownArt.reset();
    await tester.runAsync(() => TownArt.bake(3));
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    final shown = painter(tester).art!;
    expect(shown.town, Towns.village);
    // Two more bakes (another scene, a resize, two quick town switches)
    // used to free the Village art while this scene still drew it.
    await tester.runAsync(() async {
      await TownArt.bake(3, town: Towns.harbour);
      await TownArt.bake(3, town: Towns.isles);
    });
    expect(shown.isDisposed, isFalse);
    h.c.debugSetGame(h.game.copyWith(dreamlight: 5));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(painter(tester).art!.isDisposed, isFalse);
    // The scene asked for its own town again; once that bake lands the
    // old art is let go.
    await tester.runAsync(() => TownArt.bake(3));
    await tester.pump();
    expect(painter(tester).art!.town, Towns.village);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a town switch keeps a picture up until the new bake lands', (
    tester,
  ) async {
    TownArt.reset();
    await tester.runAsync(() => TownArt.bake(3));
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    h.c.debugSetGame(h.game.copyWith(town: Towns.harbour));
    await tester.pump();
    // Still baking: the last art stays (no blank frame), not a null.
    expect(painter(tester).art, isNotNull);
    expect(painter(tester).art!.isDisposed, isFalse);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();
    await tester.pump();
    expect(painter(tester).art!.town, Towns.harbour);
    expect(tester.takeException(), isNull);
  });
}
