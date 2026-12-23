import 'dart:async';

import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/building_album.dart';
import 'package:dreamloom/ui/screens/achievements_sheet.dart';
import 'package:dreamloom/ui/screens/dialogs.dart';
import 'package:dreamloom/ui/screens/event_screen.dart';
import 'package:dreamloom/ui/screens/missions_sheet.dart';
import 'package:dreamloom/ui/screens/moon_tree_screen.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// QA round 11: the 1.5 fun and content screens on a small phone (320 x 570
/// dp), scrolled to the end, at usual and largest text: nothing overflows
/// and no text is cut.
void main() {
  setUpAll(() async {
    final loader = FontLoader('Baloo2')
      ..addFont(rootBundle.load('assets/fonts/Baloo2.ttf'));
    await loader.load();
  });

  final e = GameEvents.edition(1);
  final now = DateTime.fromMillisecondsSinceEpoch(e.startMs + 3600000);

  // Day 60: a full tree, some ranks, a fifth Dawn rank.
  GameState late() => Engine.refreshMissions(
    quietGame(now: now).copyWith(
      dawnCount: 57,
      shards: 950,
      skills: {for (final n in MoonTree.nodes) n.id},
      moonRanks: {'income': 12, 'dawn': 7},
    ),
    now,
  );

  final screens = <String, void Function(BuildContext)>{
    'the event': (c) => unawaited(EventScreen.open(c)),
    'the Moon Tree': (c) => unawaited(MoonTreeScreen.open(c)),
    'Moonlit ranks': (c) =>
        unawaited(showGameSheet<void>(c, (_) => const RankSheet())),
    'missions': (c) =>
        unawaited(showGameSheet<void>(c, (_) => const MissionsSheet())),
    'the weekly chest': (c) =>
        unawaited(showGameSheet<void>(c, (_) => const MissionsSheet())),
    'the daily chest': (c) => unawaited(ChestDialog.open(c, now)),
    'the notification question': (c) =>
        unawaited(showGameDialog<void>(c, (_) => const NudgeDialog())),
    'the Loomworks album': (c) => unawaited(
      showGameSheet<void>(
        c,
        (_) => const BuildingAlbum(id: StationId.works, level: 12),
      ),
    ),
    'the Moon Well album': (c) => unawaited(
      showGameSheet<void>(
        c,
        (_) => const BuildingAlbum(id: StationId.well, level: 12),
      ),
    ),
    'achievements': (c) =>
        unawaited(showGameSheet<void>(c, (_) => const AchievementsSheet())),
  };

  for (final scale in [1.0, 2.0]) {
    for (final MapEntry(key: name, value: open) in screens.entries) {
      testWidgets('$name fits, text x$scale', (tester) async {
        final h = AppHarness(save: late())..clock.set(now);
        await h.pump(tester, width: 320, height: 570, textScale: scale);
        h.c.dismissChest();
        await h.settle(tester);
        open(tester.element(find.byTooltip('Journal')));
        await h.settle(tester, frames: 20);
        if (name == 'the weekly chest') {
          await tester.tap(find.text('Weekly'));
          await h.settle(tester);
          expect(find.byKey(const Key('weekly-chest')), findsOneWidget);
        }
        final cut = <String>{};
        for (var i = 0; i < 12; i++) {
          for (final el in find.byType(RichText).hitTestable().evaluate()) {
            final p = el.renderObject! as RenderParagraph;
            if (p.didExceedMaxLines) cut.add(p.text.toPlainText());
          }
          final g = await tester.startGesture(const Offset(160, 430));
          await g.moveBy(const Offset(0, -20));
          await g.moveBy(const Offset(0, -240));
          await g.up();
          await h.settle(tester, frames: 4);
        }
        // An overflow fails the test by itself.
        expect(cut, isEmpty);
      });
    }
  }
}
