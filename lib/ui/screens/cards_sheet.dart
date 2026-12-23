import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/content.dart';
import '../../config/towns.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';

/// Card progress text and button state for one helper.
class CardInfo {
  CardInfo(GameState g, this.loomId)
    : card = HelperCards.of(g, loomId),
      need = HelperCards.copiesForNext(g, loomId),
      promote = HelperCards.nextIsPromotion(g, loomId),
      canLevel = Engine.canLevelUpCard(g, loomId),
      maxed = HelperCards.isMaxed(g, loomId),
      maxLevel = HelperCards.maxLevel(g, HelperCards.of(g, loomId));

  final String loomId;
  final CardState card;
  final int? need;
  final bool promote;
  final bool canLevel;
  final bool maxed;
  final int maxLevel;

  bool get found => card.level > 0;
  Rarity get rarity => card.rarityEnum;

  /// "3/4 copies", "12/30 to promote", "Max level".
  String get copiesText {
    if (!found) return 'No card yet';
    if (maxed) return 'Fully grown';
    final n = need ?? 0;
    return promote
        ? '${card.copies}/$n copies to promote'
        : '${card.copies}/$n copies';
  }

  double get copiesValue =>
      need == null || need == 0 ? 1 : (card.copies / need!).clamp(0.0, 1.0);

  /// Output bonus of the current level, e.g. "+52%".
  String bonusText(GameState g) {
    final m = HelperCards.multiplier(g, loomId);
    return '+${((m - 1) * 100).round()}% output';
  }
}

/// Every helper's card across the three towns, with level-ups.
class CardsSheet extends ConsumerWidget {
  const CardsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final total = Towns.allLooms.length;
    final found = Towns.allLooms
        .where((l) => HelperCards.of(g, l.id).level > 0)
        .length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Card album'),
        Flexible(
          child: ListView.builder(
            key: const Key('cards-list'),
            shrinkWrap: true,
            itemCount: Towns.all.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 8),
                  child: Text(
                    '$found of $total helpers carded · ${HelperCards.totalLevels(g)} card levels. '
                    'Cards come from chests, missions, commissions and lucid moments.',
                    key: const Key('cards-summary'),
                    style: baloo(14, color: Palette.textDim),
                  ),
                );
              }
              final town = Towns.all[i - 1];
              return Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(town.name, style: baloo(15, weight: 800)),
                    const SizedBox(height: 6),
                    LayoutBuilder(
                      builder: (context, box) {
                        final cols = box.maxWidth < 300 ? 2 : 3;
                        final w = (box.maxWidth - (cols - 1) * 8) / cols;
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final def in town.looms)
                              SizedBox(
                                width: w,
                                child: HelperCardTile(def: def),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// A collectible card: portrait framed in its rarity colour.
class HelperCardTile extends ConsumerWidget {
  const HelperCardTile({super.key, required this.def});

  final LoomDef def;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final info = CardInfo(g, def.id);
    final rc = rarityColor(info.rarity);
    return Container(
      key: Key('card-${def.id}'),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: info.found ? Palette.cardHigh : Palette.locked,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: info.found ? rc : const Color(0x22FFFFFF),
          width: 2,
        ),
        boxShadow: [
          if (info.found && info.rarity.index >= Rarity.epic.index)
            BoxShadow(color: rc.withValues(alpha: 0.45), blurRadius: 12),
        ],
      ),
      child: Column(
        children: [
          Opacity(
            opacity: info.found ? 1 : 0.25,
            child: HelperPortrait(
              color: info.found ? Color(def.color) : const Color(0xFF555077),
              size: 44,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            info.found ? def.helperName : '?',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: baloo(14, weight: 800),
          ),
          if (info.found) ...[
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RarityBadge(info.rarity, compact: true),
                  const SizedBox(width: 4),
                  Text(
                    'Lv ${info.card.level}',
                    style: baloo(14, weight: 800, color: rc),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            SoftBar(value: info.copiesValue, color: rc, height: 4),
            const SizedBox(height: 2),
            Text(
              info.copiesText,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: baloo(14, color: Palette.textDim),
            ),
            if (info.canLevel) ...[
              const SizedBox(height: 4),
              PopButton(
                key: Key('album-level-${def.id}'),
                minWidth: 60,
                semanticLabel: info.promote
                    ? 'Promote ${def.helperName}'
                    : 'Level up ${def.helperName}',
                onPressed: () =>
                    ref.read(gameProvider.notifier).levelUpCard(def.id),
                child: Text(info.promote ? 'Promote' : 'Level up'),
              ),
            ],
          ] else
            Text(
              def.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: baloo(14, color: Palette.textDim),
            ),
        ],
      ),
    );
  }
}
