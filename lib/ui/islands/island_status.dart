import '../../config/islands.dart';
import '../../core/i18n.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/islands.dart';
import '../../game/model/game_state.dart';
import '../widgets/content_widgets.dart';

/// What the world map says about one place: its line, and how many things
/// wait there (the Islands button's badge adds them up).
class PlaceStatus {
  const PlaceStatus(this.line, {this.ready = 0});

  final String line;
  final int ready;

  /// The dream town for a null [id].
  static PlaceStatus of(GameState g, IslandId? id, DateTime now) {
    if (id == null) {
      final claims = Claimables.of(g).journal;
      if (claims > 0) {
        return PlaceStatus(
          claims == 1
              ? '1 reward to claim'
              : tr('{0} rewards to claim', [claims]),
          ready: claims,
        );
      }
      final income = Economy.automatedIncome(
        g,
        boosted: Engine.isBoosted(g, now),
      );
      return PlaceStatus(tr('Making {0} a second', [formatNumber(income)]));
    }
    final def = Islands.of(id);
    return switch (IslandRules.stage(g, id, now)) {
      IslandStage.hidden => const PlaceStatus('Somewhere past the mist…'),
      IslandStage.teaser => PlaceStatus(def.teaser),
      IslandStage.ready => const PlaceStatus(
        'Ready for a first visit!',
        ready: 1,
      ),
      IslandStage.open => PlaceStatus(def.what),
    };
  }

  /// Things waiting anywhere but where the player is.
  static int elsewhere(GameState g, DateTime now) => [null, ...IslandId.values]
      .where((id) => id != g.islands.place)
      .fold(0, (a, id) => a + of(g, id, now).ready);

  /// The other place with the most waiting, if anything waits.
  static ({IslandId? id})? busiest(GameState g, DateTime now) {
    ({IslandId? id})? best;
    var most = 0;
    for (final id in [null, ...IslandId.values]) {
      if (id == g.islands.place) continue;
      if (id != null && !IslandRules.canTravel(g, id, now)) continue;
      final n = of(g, id, now).ready;
      if (n > most) {
        most = n;
        best = (id: id);
      }
    }
    return best;
  }
}
