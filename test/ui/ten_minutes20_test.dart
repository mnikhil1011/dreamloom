import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/upgrade_chip.dart';
import 'package:dreamloom/ui/screens/tabs/upgrades_tab.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// Round 7 of 2.0: the first ten minutes, and the Upgrades menu.
void main() {
  Finder key(String k) => find.byKey(Key(k));
  final now = DateTime.fromMillisecondsSinceEpoch(1800000000000);

  GameState hiring({double light = 0}) => quietGame().copyWith(
    tutorialStep: GameState.tutorialHire,
    dreamlight: light,
  );

  group('the hiring lesson', () {
    test('price tags sell a helper, never an upgrade', () {
      for (final light in [0.0, 1e9]) {
        final g = hiring(light: light);
        final first = ChipOffer.firstHire(g);
        expect(first, isNotNull, reason: 'no way to hire: a dead end');
        expect(ChipOffer.of(g, first!, now)!.hires, isTrue);
        for (final id in ChipOffer.flow) {
          final offer = ChipOffer.of(g, StationRef(id), now);
          expect(offer?.hires ?? true, isTrue, reason: '$id');
        }
      }
    });

    test('after it, upgrades are back', () {
      final g = hiring().copyWith(tutorialStep: GameState.tutorialDone);
      final offer = ChipOffer.of(g, const StationRef.loom(0), now);
      expect(offer!.hires, isFalse);
    });

    testWidgets('the card keeps the light for the helper', (tester) async {
      final h = AppHarness(save: hiring(light: 1e6));
      await h.pump(tester);
      await h.openCard(tester, 'loom_0');
      expect(key('card-saving'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a whole lesson run hires the first helper from the map', (
    tester,
  ) async {
    final h = AppHarness(save: hiring(light: 1e6));
    await h.pump(tester);
    final first = ChipOffer.firstHire(h.game)!;
    await tester.tap(key('chip-buy-${first.spriteId}'));
    await h.settle(tester);
    expect(h.game.tutorialStep, GameState.tutorialDone);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one best thing on top, bought with one tap', (tester) async {
    final g = quietGame();
    final h = AppHarness(save: g.copyWith(dreamlight: 1e9));
    await h.pump(tester, width: 320, textScale: 1.6);
    await h.openTab(tester, 'Upgrades');
    expect(find.text('Best next'), findsOneWidget);
    final light = h.game.dreamlight;
    await h.scrollTo(tester, key('best-buy'));
    await tester.tap(key('best-buy'));
    await h.settle(tester);
    expect(h.game.dreamlight, lessThan(light));
    expect(tester.takeException(), isNull);
  });

  test('the dreamlight gift grows over the first hour', () {
    double minutes(double played) {
      final g = quietGame();
      return OfferRules.held(
        g.copyWith(stats: g.stats.copyWith(playSeconds: played)),
        AdPlacement.lightGift,
      )['minutes']!;
    }

    expect(
      [
        for (final m in [0, 30, 60, 600]) minutes(m * 60.0),
      ],
      [3, 7, 15, 15],
    );
  });

  test('what an upgrade brings is said in plain words', () {
    final g = quietGame().copyWith(dreamlight: 1e6);
    final u = Upgrades.of(
      g,
      'loom_0',
      now,
    ).firstWhere((u) => u.kind == UpKind.level);
    expect(upgradeGain(g, u), matches(RegExp(r'^\+[\d.,]+% dreams$')));
  });
}
