import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/ui/home/hud.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// QA round 11: events repeat since 1.5, but a closed event chip was
/// remembered by the event's name. Closing it during one Lantern Festival
/// hid it for every festival after.
void main() {
  testWidgets('a closed event chip comes back with the next festival', (
    tester,
  ) async {
    DateTime at(int n) => DateTime.fromMillisecondsSinceEpoch(
      GameEvents.edition(n).startMs + 3600000,
    );
    final chip = find.byKey(const Key('event-chip'));
    final h = AppHarness(
      save: quietGame(now: at(2)).copyWith(
        // Nothing left to unlock: the event is the first goal.
        unlocked: {for (final u in Unlocks.schedule) u.id},
      ),
    )..clock.set(at(2));
    await h.pump(tester);
    h.c.dismissChest();
    await h.settle(tester);
    expect(chip, findsOneWidget);
    await tester.tap(
      find.descendant(of: chip, matching: find.byKey(const Key('chip-close'))),
    );
    await h.settle(tester);
    expect(chip, findsNothing);
    expect(find.byType(GoalsButton), findsOneWidget);

    // Two hours on it is still closed; four weeks on it is a new festival.
    h.clock.advance(const Duration(hours: 2));
    h.c.advance();
    await h.settle(tester);
    expect(chip, findsNothing);
    h.clock.set(at(4));
    h.c.advance();
    h.c.dismissChest();
    await h.c.collectWelcomeBack(doubled: false);
    await h.settle(tester, frames: 40);
    expect(chip, findsOneWidget);
  });
}
