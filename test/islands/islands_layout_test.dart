import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/ui/guide/game_guide.dart';
import 'package:dreamloom/ui/guide/how_things_work.dart';
import 'package:dreamloom/ui/islands/boat_journey.dart';
import 'package:dreamloom/ui/islands/cove_sheet.dart';
import 'package:dreamloom/ui/islands/world_map.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart' show loadFonts;

/// QA, 1.6 quality bar: every new screen at 320, 360 and 411 dp wide and
/// on a 10-inch tablet, at text sizes 1.0, 1.3, 1.6 and 2.0. Nothing
/// overflows, no text is cut, and every button has a spoken label and room
/// for a finger.
void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  const sailed = IslandsState(
    boatRepaired: true,
    bottleRead: true,
    visited: {IslandId.sleepsea},
  );
  const found = IslandsState(bottleRead: true);

  final screens = <String, (String, IslandsState, void Function(BuildContext))>{
    'the letter': ('bottle-letter', found, BottleLetter.open),
    'the wreck': ('cove-sheet', found, CoveSheet.open),
    'the boat': (
      'cove-sheet',
      const IslandsState(boatRepaired: true),
      CoveSheet.open,
    ),
    'the world map': ('world-map', sailed, WorldMapPage.open),
    'the guide': ('game-guide', sailed, GameGuide.open),
    'the guide, all islands': (
      'guide-page-all',
      sailed,
      (c) => GameGuide.open(c, page: GuidePage.all),
    ),
    'how things work': ('guide-how', sailed, (c) => GameGuide.open(c, tab: 1)),
    'how islands work': (
      'how-islands',
      sailed,
      (c) => HowToButton.open(c, 'islands'),
    ),
    'the ride': (
      'journey',
      const IslandsState(boatRepaired: true),
      (c) =>
          Navigator.of(c)
              .push(BoatJourney.route(IslandId.sleepsea, onArrive: () {})),
    ),
  };

  Set<String> cutTexts() => {
    for (final el in find.byType(RichText).hitTestable().evaluate())
      if (el.renderObject case final RenderParagraph p when p.didExceedMaxLines)
        p.text.toPlainText(),
  };

  for (final (w, tall) in [
    (320.0, 570.0),
    (360.0, 640.0),
    (411.0, 890.0),
    (800.0, 1280.0),
  ]) {
    for (final scale in [1.0, 1.3, 1.6, 2.0]) {
      testWidgets('new 1.6 screens, ${w.toInt()} dp, text x$scale', (
        tester,
      ) async {
        await tester.runAsync(loadFonts);
        final wrong = <String>[];
        for (final MapEntry(key: name, value: (key, islands, open))
            in screens.entries) {
          final h = AppHarness(
            save: quietGame().copyWith(
              installMs: appStart
                  .subtract(const Duration(days: 15))
                  .millisecondsSinceEpoch,
              dawnCount: 4,
              dreamlight: 1e33,
              islands: islands,
            ),
            asIs: true,
          );
          await h.pump(tester, width: w, height: tall, textScale: scale);
          open(tester.element(find.byTooltip('Journal')));
          await h.settle(tester, frames: 20);
          expect(find.byKey(Key(key)), findsOneWidget, reason: name);
          void check(String at) {
            final e = tester.takeException();
            if (e != null) wrong.add('$name$at: ${'$e'.split('\n').first}');
            wrong.addAll([for (final t in cutTexts()) '$name$at: "$t" is cut']);
          }

          check('');
          for (final (g, what) in [
            (androidTapTargetGuideline, 'small button'),
            (labeledTapTargetGuideline, 'no label'),
          ]) {
            final r = await g.evaluate(tester);
            if (!r.passed) wrong.add('$name: $what: ${r.reason}');
          }
          if (name == 'the ride') {
            final ride = tester.state<BoatJourneyState>(
              find.byType(BoatJourney),
            )..sailed = 0.999;
            await h.settle(tester, frames: 20);
            for (var i = 0; i < 3; i++) {
              check(', line ${i + 1}');
              if (i < 2) ride.tap();
              await tester.pump(const Duration(milliseconds: 100));
            }
          } else {
            for (var i = 0; i < 6; i++) {
              final g = await tester.startGesture(Offset(w / 2, tall * 0.75));
              await g.moveBy(const Offset(0, -20));
              await g.moveBy(Offset(0, -tall * 0.35));
              await g.up();
              await h.settle(tester, frames: 4);
              check(' further down');
            }
          }
          await tester.pumpWidget(const SizedBox());
        }
        expect(wrong.toSet(), isEmpty);
      });
    }
  }
}
