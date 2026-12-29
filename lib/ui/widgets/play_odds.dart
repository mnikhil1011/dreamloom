import '../../config/companions.dart';
import '../../config/minigames.dart';
import '../../core/i18n.dart';
import '../../game/engine/minigames.dart';
import '../../game/engine/rare_dreams.dart';
import '../../game/model/game_state.dart';
import 'card_odds.dart';

String _percent(double share) {
  final p = (share * 1000).round() / 10;
  return p == p.roundToDouble() ? '${p.round()}' : p.toStringAsFixed(1);
}

/// Everything a play of [def] leaves to chance, shown wherever a play is
/// sold for gems. Null when its prizes hold nothing random.
String? playOdds(GameState g, MinigameDef def) {
  final gold = def.rewards.last;
  final silver = def.rewards[1];
  final parts = [
    if (gold.cards > 0) ...[tr('Gold wins a rare helper card.'), cardOdds(g)],
    if (gold.tamed > 0) ...[
      tr('Silver and gold tame a nightmare. It wakes as:'),
      [
        for (final e in Companions.odds.entries)
          tr('{0} ({1}% each)', [
            [
              for (final c in Companions.all)
                if (c.family == e.key) tr(c.name),
            ].join(', '),
            _percent(
              e.value / Companions.all.where((c) => c.family == e.key).length,
            ),
          ]),
      ].join(', '),
    ],
    if (gold.rareChance > 0)
      tr(
        'Chance of a rare dream: silver {0}%, gold {1}%. It is a new one {2}% of the time.',
        [
          _percent(MinigameRules.rareChance(g, def, silver)),
          _percent(MinigameRules.rareChance(g, def, gold)),
          _percent(RareDreams.newShare(g)),
        ],
      ),
  ];
  return parts.isEmpty ? null : parts.join(' ');
}
