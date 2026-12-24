import '../../core/i18n.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';

/// The odds of a random helper card, shown before anything with one is
/// bought. Every helper who can get a card is equally likely.
String cardOdds(GameState g) {
  final helpers = DreamJarRules.cardHelpers(g);
  if (helpers.length == 1) {
    return tr('The card is always for {0}.', [helpers.single]);
  }
  final percent = 100 / helpers.length;
  return tr('Card odds: {0}% each for {1}.', [
    percent == percent.roundToDouble()
        ? percent.round()
        : percent.toStringAsFixed(1),
    helpers.map(tr).join(', '),
  ]);
}
