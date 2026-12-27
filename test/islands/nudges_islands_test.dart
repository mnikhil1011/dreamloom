// Notifications in the folk's own voices (1.9), and where a tap leads.
import 'dart:io';

import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/folk.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/nudges.dart';
import 'package:dreamloom/game/model/folk_state.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/sea_state.dart';
import 'package:dreamloom/services/nudge_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'sea_test_utils.dart';

void main() {
  // Nine in the morning, so that no night moves anything.
  final now = DateTime(2027, 3, 10, 9);
  final ms = now.millisecondsSinceEpoch;

  GameState game({
    bool town = true,
    bool islands = true,
    int tripMinutes = 120,
    int rest = 0,
    int buildMinutes = 0,
  }) {
    final s = atSea(
      seaMid.copyWith(
        trips: [
          CrewTrip(layer: 0, startMs: ms, minutes: tripMinutes),
          null,
          null,
        ],
      ),
    );
    return s.copyWith(
      settings: s.settings.copyWith(notifyTown: town, notifyIslands: islands),
      growth: s.growth.copyWith(
        jobs: [
          if (buildMinutes > 0)
            BuildJob(
              id: 'venue_inn',
              kind: BuildKind.build,
              startMs: ms,
              endMs: ms + buildMinutes * 60000,
            ),
        ],
      ),
      islands: s.islands.copyWith(
        visited: {IslandId.sleepsea},
        folk: [
          for (final f in Folk.values)
            FolkState(
              restUntilMs: f == Folk.mossback && rest > 0
                  ? ms + rest * 60000
                  : 0,
            ),
        ],
      ),
    );
  }

  Nudge? of(GameState g, NudgeKind k) =>
      Nudges.plan(g, now).where((n) => n.kind == k).firstOrNull;

  test('Mossback says when the last diver is back', () {
    final n = of(game(), NudgeKind.island)!;
    expect(n.at, now.add(const Duration(hours: 2)));
    expect(n.title, 'Mossback');
    expect(n.place, 'sleepsea');
    expect(of(game(islands: false), NudgeKind.island), isNull);
    expect(of(game(tripMinutes: 5), NudgeKind.island), isNull);
  });

  test('Luma says which building is done', () {
    final n = of(game(buildMinutes: 90), NudgeKind.building)!;
    expect(n.at, now.add(const Duration(minutes: 90)));
    expect(n.title, 'Luma');
    expect(n.place, Nudge.town);
    expect(of(game(buildMinutes: 90, town: false), NudgeKind.building), isNull);
    expect(of(game(), NudgeKind.building), isNull);
  });

  test('a favour is told when it comes up, not one that waits already', () {
    final n = of(game(rest: 300), NudgeKind.favour)!;
    expect(n.at, now.add(const Duration(hours: 5)));
    expect(n.body, Nudges.favourLine(Folk.mossback));
    expect(n.place, 'sleepsea');
    expect(of(game(), NudgeKind.favour), isNull);
  });

  test('still two a day, and never at night', () {
    final g = game(rest: 300, buildMinutes: 90);
    final all = g.copyWith(
      settings: g.settings.copyWith(notifyStorage: true, notifyTries: true),
    );
    for (var h = 0; h < 24; h++) {
      final plan = Nudges.plan(all, DateTime(2027, 3, 10, h));
      final days = <int, int>{};
      for (final n in plan) {
        days[n.at.day] = (days[n.at.day] ?? 0) + 1;
        expect(n.at.hour, inInclusiveRange(8, 21));
      }
      expect(days.values.every((n) => n <= Nudges.perDay), isTrue);
    }
  });

  test('the chest: tomorrow’s, and only when today’s was opened', () {
    final g = game(town: false, islands: false);
    final yes = g.copyWith(settings: g.settings.copyWith(notifyChest: true));
    expect(of(yes.copyWith(chestLastDay: 0), NudgeKind.chest), isNull);
    final opened = yes.copyWith(chestLastDay: localDayIndex(now));
    final n = of(opened, NudgeKind.chest)!;
    expect(n.at, DateTime(2027, 3, 11, Nudges.chestHour));
    expect(n.place, Nudge.town);
    expect(
      of(g.copyWith(chestLastDay: localDayIndex(now)), NudgeKind.chest),
      isNull,
    );
  });

  test('the phone knows every kind', () {
    final kt = File(
      'android/app/src/main/kotlin/com/dreamloom/idle/NudgeBridge.kt',
    ).readAsStringSync();
    expect(kt, contains('KINDS = ${NudgeKind.values.length}\n'));
  });

  Future<(AppHarness, FakeNudges)> open(
    WidgetTester tester,
    String? tapped,
  ) async {
    final phone = FakeNudges()..tapped = tapped;
    final h = AppHarness(save: atSea(seaMid), asIs: true, nudges: phone);
    await h.pump(tester);
    await h.settle(tester);
    return (h, phone);
  }

  testWidgets('a tap opens the place it spoke of', (tester) async {
    final (h, phone) = await open(tester, Nudge.town);
    expect(h.game.islands.place, isNull);
    // And while the game was only put away.
    for (final (to, there) in [
      ('sleepsea', IslandId.sleepsea),
      (null, IslandId.sleepsea),
      ('town', null),
      ('nowhere', null),
    ]) {
      await h.c.onPause();
      phone.tapped = to;
      h.c.onResume();
      await h.settle(tester);
      expect(h.game.islands.place, there, reason: '$to');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('and what was left open makes room for it', (tester) async {
    final (h, phone) = await open(tester, Nudge.town);
    final journal = find.byKey(const Key('journal-list'));
    // The builders are done: not under the Shop, and not under a sheet.
    for (final to in ['town', 'sleepsea']) {
      if (to == 'town') await h.openTab(tester, 'Shop');
      await h.tap(tester, 'journal');
      await h.settle(tester);
      expect(journal, findsOneWidget);
      await h.c.onPause();
      phone.tapped = to;
      h.c.onResume();
      await h.settle(tester, frames: 16);
      expect(journal, findsNothing, reason: to);
      expect(h.container.read(gameProvider).tab, 0);
      expect(h.game.islands.place?.name ?? 'town', to);
    }
    // Coming back without one leaves everything as it was.
    h.c.travel(null);
    await h.settle(tester);
    await h.tap(tester, 'journal');
    await h.settle(tester);
    await h.c.onPause();
    h.c.onResume();
    await h.settle(tester, frames: 16);
    expect(journal, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('never to an island not yet visited', (tester) async {
    final (h, _) = await open(tester, 'dunes');
    expect(h.game.islands.place, IslandId.sleepsea);
  });

  testWidgets('the card shows one, on every size', (tester) async {
    await tester.runAsync(loadFonts);
    for (final (w, tall, scale) in [
      (320.0, 570.0, 2.0),
      (360.0, 760.0, 1.0),
      (800.0, 1280.0, 1.3),
    ]) {
      final h = AppHarness(
        save: atSea(seaMid),
        asIs: true,
        nudges: FakeNudges(),
      );
      await h.pump(tester, width: w, height: tall, textScale: scale);
      h.c.debugAskNudges();
      await h.settle(tester, frames: 20);
      expect(find.byKey(const Key('nudge-ask')), findsOneWidget);
      if (w == 360) await capture(tester, const Key('screen'), 'nudge_card');
      await h.tap(tester, 'nudge-no');
      await h.settle(tester);
      expect(tester.takeException(), isNull, reason: '$w');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
