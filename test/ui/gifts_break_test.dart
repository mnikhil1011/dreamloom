// 1.9.1: after the last ad of a sitting, Dreamlight and the helper cards
// said "More tomorrow" although a break of half an hour brings them back.
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/shop/gifts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  test('after the last ad of a sitting every gift asks for a break', () {
    final ms = appStart.millisecondsSinceEpoch;
    var g = quietGame();
    g = g.copyWith(
      offers: g.offers.copyWith(session: Offers.perSession),
      growth: g.growth.copyWith(
        jobs: [
          BuildJob(
            id: 'loom_0',
            kind: BuildKind.look,
            startMs: ms,
            endMs: ms + 2 * 3600 * 1000,
          ),
        ],
      ),
    );
    for (final k in Gift.values) {
      final v = GiftView.of(g, appStart, k);
      expect(v.can, isFalse, reason: k.name);
      expect(v.line, 'Back after a break', reason: k.name);
    }
    // And so it is.
    final back = OfferRules.sitDown(g, const Duration(hours: 1));
    expect(GiftView.of(back, appStart, Gift.light).can, isTrue);
    expect(GrowthRules.canCut(back, 'loom_0', appStart), isTrue);
  });

  test('used up for the day is still "More tomorrow"', () {
    var g = quietGame();
    for (var i = 0; i < 10; i++) {
      g = OfferRules.stamp(g, appStart, 'lightGift');
    }
    expect(GiftView.of(g, appStart, Gift.light).line, 'More tomorrow');
  });
}
