import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/ui/home/hud.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// QA: closed goal chips were kept in memory only, so every one came back
/// each time the app started. They return only when their content changes.
void main() {
  Finder closeOf(String chip) => find.descendant(
    of: find.byKey(Key(chip)),
    matching: find.byKey(const Key('chip-close')),
  );

  testWidgets('a closed chip stays closed after the app restarts', (
    tester,
  ) async {
    var h = AppHarness(save: quietGame());
    await h.pump(tester);
    expect(find.byKey(const Key('next-unlock')), findsOneWidget);
    await tester.tap(closeOf('next-unlock'));
    await h.settle(tester);
    expect(find.byKey(const Key('next-unlock')), findsNothing);

    // Reopen from the save.
    final saved = h.game;
    await tester.pumpWidget(const SizedBox());
    h = AppHarness(save: saved, asIs: true);
    await h.pump(tester);
    expect(find.byType(HudChips), findsOneWidget);
    expect(find.byKey(const Key('next-unlock')), findsNothing);

    // A new goal still brings it back.
    final id = Engine.nextUnlock(h.game)!.def.id;
    h.c.debugSetGame(h.game.copyWith(unlocked: {...h.game.unlocked, id}));
    await h.settle(tester);
    expect(find.byKey(const Key('next-unlock')), findsOneWidget);
  });

  testWidgets('a closed boost chip returns for the next boost', (tester) async {
    final ms0 = appStart.millisecondsSinceEpoch;
    final h = AppHarness(save: quietGame().copyWith(boostEndMs: ms0 + 3600000));
    await h.pump(tester);
    await tester.tap(closeOf('boost-chip'));
    await h.settle(tester);
    expect(find.byKey(const Key('boost-chip')), findsNothing);
    h.c.debugSetGame(h.game.copyWith(boostEndMs: ms0 + 7200000));
    await h.settle(tester);
    expect(find.byKey(const Key('boost-chip')), findsOneWidget);
  });
}
