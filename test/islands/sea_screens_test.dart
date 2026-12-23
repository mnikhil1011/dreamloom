// The Sleepsea in pictures (docs/screens15/ with CAPTURE_SCREENSHOTS=1);
// without it the scenes still run as checks.
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/engine/dive.dart';
import 'package:dreamloom/game/model/sea_state.dart';
import 'package:dreamloom/ui/islands/sea/dive_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'sea_test_utils.dart';

void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  Future<AppHarness> open(WidgetTester tester, SeaState sea) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(save: atSea(sea), asIs: true);
    await h.pump(tester, width: 360, height: 760);
    return h;
  }

  Future<void> shot(WidgetTester tester, String name) async {
    for (var i = 0; i < 3; i++) {
      await settleReal(tester, ms: 250);
      await tester.pump(const Duration(milliseconds: 30));
    }
    await capture(tester, const Key('screen'), name);
  }

  for (final (name, sea) in [
    ('new', seaNew),
    ('mid', seaMid),
    ('late', seaLate),
  ]) {
    testWidgets('the Sleepsea, $name', (tester) async {
      await open(tester, sea);
      await shot(tester, 'sea_$name');
      // The keeper says a line, then lets the player be.
      await tester.pump(const Duration(milliseconds: 1500));
      await shot(tester, 'sea_${name}_line');
      expect(find.byKey(const Key('keeper-line')), findsOneWidget);
      await tester.pump(const Duration(seconds: 9));
      await tester.pump();
      expect(find.byKey(const Key('keeper-line')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('its sheets', (tester) async {
    final h = await open(tester, seaMid);
    for (final id in ['bell', 'reef', 'station', 'finds']) {
      await h.tap(tester, 'sea-nav-$id');
      await h.settle(tester, frames: 15);
      await shot(tester, 'sea_sheet_$id');
      Navigator.of(tester.element(find.byKey(Key('$id-sheet')))).pop();
      await h.settle(tester, frames: 15);
    }
    await h.tap(tester, 'dive-layers');
    await h.settle(tester, frames: 15);
    await shot(tester, 'sea_sheet_layers');
  });

  for (final (name, sea) in [('first', seaNew), ('mid', seaMid)]) {
    testWidgets('a dive, $name', (tester) async {
      final h = await open(tester, sea);
      await h.tap(tester, 'dive');
      await h.settle(tester, frames: 10);
      final d = tester.state<DiveScreenState>(find.byType(DiveScreen));
      for (var i = 0; i < 45; i++) {
        d.advance(0.1);
      }
      d.ping();
      for (var i = 0; i < 4; i++) {
        d.advance(0.1);
      }
      await tester.pump();
      await shot(tester, 'sea_dive_$name');
      final seen = <DiveEventKind>{};
      for (var i = 0; i < 4000 && !d.run.over; i++) {
        d.advance(0.1);
        for (final f in d.run.water) {
          if (d.run.visible(f)) d.run.grab(f);
        }
        if (i % 30 == 0) d.run.ping();
        final e = d.run.event;
        if (e != null && d.run.time > e.at + 1 && seen.add(e.kind)) {
          await tester.pump();
          await shot(tester, 'sea_dive_${name}_${e.kind.name}');
        }
        if (seen.length >= 3) break;
      }
      if (!d.run.over) await h.tap(tester, 'dive-surface');
      await h.settle(tester, frames: 25);
      expect(find.byKey(const Key('haul')), findsOneWidget);
      await shot(tester, 'sea_haul_$name');
    });
  }
}
