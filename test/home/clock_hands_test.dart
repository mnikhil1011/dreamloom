import 'dart:convert';
import 'dart:io';

import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/home/venue_sheet.dart';
import 'package:dreamloom/ui/world/clock_hands.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

void main() {
  test('the hands turn like on any clock', () {
    expect(ClockHands.turns(0), (hour: 0.0, minute: 0.0));
    expect(ClockHands.turns(15 * 60), (hour: 0.25, minute: 0.0));
    expect(ClockHands.turns(6 * 60 + 30).minute, 0.5);
    // Half past six: the small hand is halfway to the seven.
    expect(ClockHands.turns(6 * 60 + 30).hour, closeTo(6.5 / 12, 1e-9));
  });

  test('the pictures still have the size the hands are placed for', () {
    final facts = jsonDecode(
      File('assets/3d/sprites/manifest.json').readAsStringSync(),
    );
    Map<String, dynamic> of(String name) {
      Map<String, dynamic>? found;
      void look(Object? o) {
        if (o is! Map<String, dynamic>) return;
        if (o[name] case final Map<String, dynamic> m) found = m;
        o.values.forEach(look);
      }

      look(facts);
      return found!;
    }

    ClockHands.heights.forEach((name, height) {
      expect(of(name)['h'], height, reason: name);
      expect((of(name)['anchor'] as List).first, ClockHands.faces[name]!.dx);
    });
  });

  testWidgets('the tower shows the time of the phone', (tester) async {
    await tester.runAsync(loadFonts);
    final q = playedFor(const Duration(minutes: 30));
    final save = q.copyWith(
      venues: q.venues.withVenue(Venues.clock.id, const VenueState(level: 1)),
    );
    final bank = testBank(decodeScale: 0.5);
    await preloadTown(tester, bank, save);
    final h = AppHarness(save: save, sprites: () => bank);
    h.clock.advance(const Duration(minutes: 40));
    await h.pump(tester, width: 360, height: 800);
    await settleReal(tester, ms: 400);
    h.c.dismissChest();
    await h.c.collectWelcomeBack(doubled: false);
    final now = h.clock.now().toLocal();
    expect(ClockHands.now.value, now.hour * 60 + now.minute);
    h.world.home.flyTo(TownMap.venues['clock']!, zoom: 1.6);
    await h.settle(tester, frames: 60);
    await settleReal(tester, ms: 600);
    await h.settle(tester);
    await capture(tester, const Key('screen'), 'clock_map');
    h.world.openCard('venue_clock');
    await h.settle(tester);
    expect(find.byType(VenueSheet), findsOneWidget);
    await settleReal(tester, ms: 600);
    await h.settle(tester);
    expect(tester.takeException(), isNull);
    await capture(tester, const Key('screen'), 'clock_card');
  });
}
