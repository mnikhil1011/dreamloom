import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import 'home_test_utils.dart';

/// QA round 11 (Android 14 emulator): in Harbour City the tide gauge sat on
/// top of Welcome back and covered part of "Collect". It is drawn over the
/// whole town, so it covered an open station card too.
void main() {
  final gauge = find.byKey(const Key('tide-gauge'));

  GameState harbour(GameState g) => g.copyWith(town: Towns.harbour);

  testWidgets('no tide gauge over Welcome back', (tester) async {
    final h = AppHarness(save: harbour(playedFor(const Duration(minutes: 20))));
    h.clock.advance(const Duration(hours: 2));
    await h.pump(tester);
    h.c.dismissChest();
    await h.settle(tester);
    expect(h.c.state.welcomeBack, isNotNull);
    expect(gauge, findsNothing);
    await h.c.collectWelcomeBack(doubled: false);
    await h.settle(tester, frames: 40);
    expect(gauge, findsOneWidget, reason: 'back once it is collected');
  });

  testWidgets('no tide gauge over a station card', (tester) async {
    final h = AppHarness(save: harbour(quietGame()));
    await h.pump(tester);
    expect(gauge, findsOneWidget);
    await h.openCard(tester, 'well');
    await h.settle(tester);
    expect(gauge, findsNothing);
    h.world.home.select(null);
    await h.settle(tester);
    expect(gauge, findsOneWidget);
  });
}
