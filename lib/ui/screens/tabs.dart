import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../config/content.dart';
import '../../config/moon_tree.dart';
import '../../config/towns.dart';
import '../widgets/commission_card.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/loom_card.dart';
import 'cards_sheet.dart';
import 'dialogs.dart';
import 'event_screen.dart';
import 'moon_tree_screen.dart';

// ------------------------------------------------------------------ Town

class TownTab extends ConsumerWidget {
  const TownTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(
    key: const Key('town-list'),
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
    children: [
      const EventBanner(),
      const CommissionPanel(),
      const Center(child: BuyModeToggle()),
      const SizedBox(height: 8),
      for (var i = 0; i < Balance.looms.length; i++) ...[
        LoomCard(index: i),
        const SizedBox(height: 8),
      ],
    ],
  );
}

// -------------------------------------------------------------- Upgrades

class _UpgradeItem {
  _UpgradeItem({
    required this.key,
    required this.title,
    required this.effect,
    required this.cost,
    required this.affordable,
    required this.onBuy,
    this.icon,
    this.locked = false,
    this.lockedReason,
  });

  final String key;
  final String title;
  final String effect;
  final double cost;
  final bool affordable;
  final VoidCallback onBuy;
  final String? icon;
  final bool locked;
  final String? lockedReason;
}

class UpgradesTab extends ConsumerWidget {
  const UpgradesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    String fmt(double v) => Economy.format(v, g);
    final items = <_UpgradeItem>[];
    for (var i = 0; i < g.looms.length; i++) {
      final def = Engine.loomDef(g, i);
      final cost = Engine.loomUpgradeCost(g, i);
      if (cost == null) continue;
      final loom = g.looms[i];
      items.add(
        _UpgradeItem(
          key: 'up-$i',
          title: '${def.name} ${'I' * (loom.upgrades + 1)}',
          effect:
              'x${Balance.loomUpgradeMultiplier.toInt()} ${def.name.toLowerCase()} output',
          cost: cost,
          affordable: Engine.canBuyLoomUpgrade(g, i),
          onBuy: () => c.buyLoomUpgrade(i),
          icon: def.icon,
          locked: !loom.owned,
          lockedReason: 'Unlock ${def.name} first',
        ),
      );
    }
    final globalCost = Engine.globalUpgradeCost(g);
    if (globalCost != null) {
      final need = Balance.globalUpgradeLevels[g.globalUpgrades];
      items.add(
        _UpgradeItem(
          key: 'up-global',
          title: 'Moonlit workshop ${'I' * (g.globalUpgrades + 1)}',
          effect: 'x${Balance.globalUpgradeMultiplier.toInt()} every loom',
          cost: globalCost,
          affordable:
              Engine.globalUpgradeUnlocked(g) && g.dreamlight >= globalCost,
          onBuy: c.buyGlobalUpgrade,
          icon: 'cur_moonstone',
          locked: !Engine.globalUpgradeUnlocked(g),
          lockedReason: 'All looms to level $need',
        ),
      );
    }
    final capCost = Engine.offlineCapUpgradeCost(g);
    if (capCost != null) {
      final hours = Economy.offlineCapSeconds(g) / 3600;
      items.add(
        _UpgradeItem(
          key: 'up-offline',
          title: 'Deeper sleep',
          effect:
              'Town dreams for ${(hours + Balance.offlineCapStepHours).toInt()} h while you’re away (now ${hours.toInt()} h)',
          cost: capCost,
          affordable: g.dreamlight >= capCost,
          onBuy: c.buyOfflineCapUpgrade,
          icon: 'cur_dreamlight',
        ),
      );
    }
    // Affordable first, then the rest by cost, locked last.
    int rank(_UpgradeItem u) => u.locked ? 2 : (u.affordable ? 0 : 1);
    items.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : a.cost.compareTo(b.cost);
    });
    if (items.isEmpty) {
      return const Center(
        child: Text('Every upgrade is yours. Time for Dawn!'),
      );
    }
    return ListView.separated(
      key: const Key('upgrades-list'),
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final u = items[i];
        return Opacity(
          opacity: u.locked ? 0.5 : 1,
          child: GlowCard(
            key: Key(u.key),
            child: Row(
              children: [
                if (u.icon != null) GameIcon(u.icon!, size: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u.title, style: baloo(15, weight: 700)),
                      Text(
                        u.locked ? u.lockedReason ?? '' : u.effect,
                        style: baloo(12, color: Palette.textDim),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                PopButton(
                  key: Key('${u.key}-buy'),
                  semanticLabel: 'Buy ${u.title}',
                  onPressed: u.affordable && !u.locked ? u.onBuy : null,
                  child: Text(fmt(u.cost)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// --------------------------------------------------------------- Helpers

class HelpersTab extends ConsumerWidget {
  const HelpersTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final golden = Engine.hasGoldenNightcaps(g);
    return ListView.separated(
      key: const Key('helpers-list'),
      padding: const EdgeInsets.all(12),
      itemCount: Balance.looms.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final def = Balance.looms[i];
        final loom = g.looms[i];
        return GlowCard(
          key: Key('helper-$i'),
          glow: loom.hasHelper ? Color(def.color) : null,
          child: Row(
            children: [
              Opacity(
                opacity: loom.owned ? 1 : 0.4,
                child: HelperPortrait(
                  color: Color(def.color),
                  size: 52,
                  golden: golden,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(def.helperName, style: baloo(16, weight: 700)),
                    Text(
                      loom.hasHelper
                          ? 'Spinning ${def.name.toLowerCase()} for you'
                          : loom.owned
                          ? 'Runs ${def.name.toLowerCase()} on their own'
                          : 'Unlock ${def.name} first',
                      style: baloo(12, color: Palette.textDim),
                    ),
                  ],
                ),
              ),
              if (loom.hasHelper)
                const Icon(Icons.check_circle_rounded, color: Palette.moonGold)
              else
                PopButton(
                  key: Key('hire-$i'),
                  semanticLabel: 'Hire ${def.helperName}',
                  onPressed: Engine.canHire(g, i)
                      ? () => c.hireHelper(i)
                      : null,
                  child: Text('Hire\n${Economy.format(def.helperCost, g)}'),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------ Dawn

class DawnTab extends ConsumerWidget {
  const DawnTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final gain = Economy.dawnGain(g);
    final can = Economy.canDawn(g);
    final bonusNow = (Balance.moonstoneBonus * g.moonstones * 100).round();
    final bonusAfter = (Balance.moonstoneBonus * (g.moonstones + gain) * 100)
        .round();
    final nextNeeded = g.moonstones + Balance.dawnMinGain;
    final earnedNeeded =
        nextNeeded * nextNeeded * Balance.moonstoneDivisor - g.totalEarned;
    return ListView(
      key: const Key('dawn-tab'),
      padding: const EdgeInsets.all(16),
      children: [
        Center(child: GameIcon('cur_moonstone', size: 72)),
        const SizedBox(height: 8),
        Text(
          'Moonstones: ${formatNumber(g.moonstones.toDouble())}',
          key: const Key('moonstones'),
          textAlign: TextAlign.center,
          style: baloo(22, weight: 800),
        ),
        Text(
          'Each adds ${(Balance.moonstoneBonus * 100).round()}% to all earnings, forever. Now +$bonusNow%.',
          textAlign: TextAlign.center,
          style: baloo(13, color: Palette.textDim),
        ),
        const SizedBox(height: 16),
        GlowCard(
          glow: can ? Palette.moonGold : null,
          child: Column(
            children: [
              Text('A Dawn now adds', style: baloo(14, color: Palette.textDim)),
              Text(
                '+$gain moonstones',
                key: const Key('dawn-gain'),
                style: baloo(26, weight: 800, color: Palette.moonGold),
              ),
              Text('New bonus: +$bonusAfter%', style: baloo(14)),
              const SizedBox(height: 12),
              PopButton(
                key: const Key('dawn-button'),
                semanticLabel: 'End the night',
                onPressed: can ? () => confirmDawn(context, ref) : null,
                child: const Text('End the night'),
              ),
              const SizedBox(height: 8),
              Text(
                can
                    ? 'Looms, helpers and upgrades reset. Moonstones, stars and purchases stay.'
                    : 'Earn ${Economy.format(earnedNeeded, g)} more dreamlight to light the dawn (needs ${Balance.dawnMinGain} or more).',
                textAlign: TextAlign.center,
                style: baloo(12, color: Palette.textDim),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Dawns so far: ${g.dawnCount}',
          textAlign: TextAlign.center,
          style: baloo(13, color: Palette.textDim),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Shop

class ShopTab extends ConsumerWidget {
  const ShopTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(gameProvider);
    // The game clock, read on every rebuild (every tick), never cached.
    final now = ref.read(gameProvider.notifier).now;
    final g = model.game!;
    final c = ref.read(gameProvider.notifier);
    String price(String id) => model.products[id]?.price ?? '…';
    final pending = model.pendingProducts;

    Widget product(
      String id,
      String title,
      String detail, {
      bool owned = false,
      bool best = false,
    }) => GlowCard(
      key: Key('product-$id'),
      glow: best ? Palette.moonGold : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(title, style: baloo(15, weight: 700))),
                    if (best) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: Palette.moonGold,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Best value',
                          style: baloo(11, weight: 700, color: Palette.skyTop),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(detail, style: baloo(12, color: Palette.textDim)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (owned)
            Text(
              'Owned',
              style: baloo(14, weight: 700, color: Palette.moonGold),
            )
          else if (pending.contains(id))
            Text('Waiting…', style: baloo(13, color: Palette.textDim))
          else
            PopButton(
              key: Key('buy-$id'),
              semanticLabel: 'Buy $title for ${price(id)}',
              // No price from Play yet: the button waits, so the price
              // always shows before a purchase.
              onPressed: model.products.containsKey(id)
                  ? () => c.buyProduct(id)
                  : null,
              child: Text(price(id)),
            ),
        ],
      ),
    );

    Widget spend(
      String key,
      String title,
      String detail,
      String button,
      VoidCallback? onPressed,
    ) => GlowCard(
      key: Key(key),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: baloo(15, weight: 700)),
                Text(detail, style: baloo(12, color: Palette.textDim)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PopButton(
            key: Key('$key-go'),
            semanticLabel: title,
            onPressed: onPressed,
            child: Text(button),
          ),
        ],
      ),
    );

    final canBoost = Engine.canAddBoost(g, now);
    final adsLeft = Engine.freeStarAdsLeft(g, now);
    final adLabel = g.removeAds ? 'Free' : 'Watch ad';
    final warpShort =
        Engine.rewardIncome(g, now) * Balance.timeWarpShortHours * 3600;
    final warpLong =
        Engine.rewardIncome(g, now) * Balance.timeWarpLongHours * 3600;
    String fmt(double v) => Economy.format(v, g);

    return ListView(
      key: const Key('shop-list'),
      padding: const EdgeInsets.all(12),
      children: [
        Text('Treasures', style: baloo(18, weight: 700)),
        const SizedBox(height: 6),
        if (Engine.starterPackOffered(g, now)) ...[
          product(
            'starter_pack',
            'Starter pack',
            '${Balance.starterPackStars} stars and a ${Balance.starterPackBoostHours.toInt()}-hour boost. Ends in ${formatDuration(Duration(milliseconds: g.starterPackDeadlineMs! - now.millisecondsSinceEpoch))}',
          ),
          const SizedBox(height: 8),
        ],
        product(
          'remove_ads',
          'Remove ads',
          'Ad rewards arrive instantly with no ad.',
          owned: g.removeAds,
        ),
        const SizedBox(height: 8),
        product(
          'golden_loom',
          'Golden loom',
          'Permanent 2x income that survives every Dawn.',
          owned: g.goldenLoom,
        ),
        for (final e in Balance.starPacks.entries) ...[
          const SizedBox(height: 8),
          product(
            e.key,
            '${formatNumber(e.value.toDouble())} stars',
            'A pouch of stars.',
            best: e.key == 'stars_300',
          ),
        ],
        const SizedBox(height: 16),
        Text('Spend stars', style: baloo(18, weight: 700)),
        const SizedBox(height: 6),
        spend(
          'boost-stars',
          '2x boost, ${Balance.boostHours.toInt()} hours',
          canBoost
              ? 'Doubles all earnings, even while away. Stacks to ${Balance.boostMaxHours.toInt()} h.'
              : 'Boost is full (${Balance.boostMaxHours.toInt()} h).',
          '${Balance.boostStarCost} ★',
          canBoost && g.stars >= Balance.boostStarCost
              ? c.boostWithStars
              : null,
        ),
        const SizedBox(height: 8),
        spend(
          'warp-short',
          'Time warp, 1 hour',
          'Earn ${fmt(warpShort)} now.',
          '${Balance.timeWarpShortStars} ★',
          g.stars >= Balance.timeWarpShortStars
              ? () => c.timeWarp(long: false)
              : null,
        ),
        const SizedBox(height: 8),
        spend(
          'warp-long',
          'Time warp, 4 hours',
          'Earn ${fmt(warpLong)} now.',
          '${Balance.timeWarpLongStars} ★',
          g.stars >= Balance.timeWarpLongStars
              ? () => c.timeWarp(long: true)
              : null,
        ),
        const SizedBox(height: 16),
        Text('Free', style: baloo(18, weight: 700)),
        const SizedBox(height: 6),
        spend(
          'boost-ad',
          '2x boost, ${Balance.boostHours.toInt()} hours',
          'Watch a short ad.',
          adLabel,
          canBoost ? c.boostWithAd : null,
        ),
        const SizedBox(height: 8),
        spend(
          'stars-ad',
          '${Balance.freeStarsPerAd} free stars',
          '$adsLeft left today.',
          adLabel,
          adsLeft > 0 ? c.freeStarsWithAd : null,
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            key: const Key('restore'),
            onPressed: c.restorePurchases,
            child: Text('Restore purchases', style: baloo(14)),
          ),
        ),
        Text(
          'Prices are shown before you buy. No random or loot-box rewards.',
          textAlign: TextAlign.center,
          style: baloo(11, color: Palette.textDim),
        ),
      ],
    );
  }
}
