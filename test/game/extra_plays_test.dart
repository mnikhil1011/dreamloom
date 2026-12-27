import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/minigames.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2027, 3, 10, 12);

void main() {
  test('plays used up: one more by ad, then two for gems, then tomorrow', () {
    final base = GameState.initial(_now.millisecondsSinceEpoch);
    var g = base.copyWith(
      tutorialStep: GameState.tutorialDone,
      stars: 100,
      dreamlight: 1e15,
      stats: base.stats.copyWith(playSeconds: 1e5),
      growth: base.growth.copyWith(town: 40),
    );
    final id = Minigames.shipped.first.id;
    g = g.copyWith(minigames: {id: const MinigameState(level: 1, plays: 2)});
    GameState drain(GameState s) {
      for (var i = 0; i < 30 && MinigameRules.canStart(s, id, _now); i++) {
        s = MinigameRules.simulatePlay(s, id, _now);
      }
      return s;
    }

    expect(OfferRules.playGems(g, id, _now), isNull, reason: 'plays left');
    g = drain(g);
    expect(MinigameRules.canStart(g, id, _now), isFalse);
    expect(OfferRules.canAddPlay(g, id, _now), isTrue);
    expect(OfferRules.playGems(g, id, _now), isNull, reason: 'the ad first');
    g = drain(OfferRules.addPlay(g, id, _now));
    expect(OfferRules.canAddPlay(g, id, _now), isFalse);

    for (final gems in Offers.playGems) {
      expect(OfferRules.playGems(g, id, _now), gems);
      final poor = g.copyWith(stars: gems - 1);
      expect(OfferRules.buyPlay(poor, id, _now), same(poor));
      final paid = OfferRules.buyPlay(g, id, _now);
      expect(paid.stars, g.stars - gems);
      expect(MinigameRules.canStart(paid, id, _now), isTrue);
      g = drain(paid);
    }
    expect(OfferRules.playGems(g, id, _now), isNull);
    expect(OfferRules.buyPlay(g, id, _now), same(g));
    expect(g.offers.used.keys, contains('gemPlay:$id'));
    expect(g.offers.total, 1, reason: 'only ${AdPlacement.minigamePlay.name}');
  });
}
