import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../game/engine/economy.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/home_overlay.dart';
import '../widgets/murmur_ticker.dart';
import '../widgets/top_bar.dart';
import '../widgets/town_scene.dart';
import '../widgets/tutorial_banner.dart';
import 'dialogs.dart';
import 'tabs.dart';
import '../widgets/ui_zoom.dart';

/// The one main screen: top bar, town scene, the current tab and the
/// bottom navigation. Pop-ups are driven by the controller's model.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.animateScene = true});

  final bool animateScene;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _dialogOpen = false;

  /// Shows whichever pop-up the model asks for, one at a time:
  /// Welcome back, then the daily chest, then the nightmare bonus.
  void _maybeShowDialog() {
    if (_dialogOpen || !mounted) return;
    // Always read the current model: a captured snapshot could be stale
    // and reopen a pop-up that was just dismissed.
    final m = ref.read(gameProvider);
    final now = ref.read(gameProvider.notifier).now;
    Widget? dialog;
    if (m.welcomeBack != null) {
      dialog = const WelcomeBackDialog();
    } else if (m.showChest) {
      dialog = ChestDialog(now: now);
    } else if (m.nightmareAdOffer) {
      dialog = NightmareAdDialog(now: now);
    }
    if (dialog == null) return;
    _dialogOpen = true;
    final shown = dialog;
    final c = ref.read(gameProvider.notifier);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UiZoom(
        child: PopScope(
          // Back answers the pop-up instead of just hiding it (it would come
          // straight back, as the model still wants it): Welcome back
          // collects, the chest waits for later, the nightmare offer is
          // declined.
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            switch (shown) {
              case WelcomeBackDialog():
                c.collectWelcomeBack(doubled: false);
              case ChestDialog():
                c.dismissChest();
              default:
                c.dismissNightmareAd();
            }
          },
          child: _AutoClose(
            stillWanted: (m) => switch (shown) {
              WelcomeBackDialog() => m.welcomeBack != null,
              ChestDialog() => m.showChest,
              _ => m.nightmareAdOffer,
            },
            child: shown,
          ),
        ),
      ),
    ).then((_) {
      _dialogOpen = false;
      if (mounted) _maybeShowDialog();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AppModel>(gameProvider, (prev, next) {
      if (next.message != null &&
          next.message!.isNotEmpty &&
          next.messageId != prev?.messageId) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(next.message!)));
      }
      if (prev?.lastNightmareReward != next.lastNightmareReward &&
          next.lastNightmareReward > 0 &&
          next.game!.stats.nightmaresChased !=
              prev?.game?.stats.nightmaresChased) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 2),
              content: Text(
                'Nightmare chased away! +${Economy.format(next.lastNightmareReward, next.game!)} dreamlight',
              ),
            ),
          );
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowDialog());
    });
    final tab = ref.watch(gameProvider.select((m) => m.tab));
    final c = ref.read(gameProvider.notifier);
    // "Bold text" changes every baloo() style, so a change rebuilds the
    // whole screen (the key) rather than only the widgets that ask.
    final bold = MediaQuery.boldTextOf(context);
    BoldText.sync(bold);
    final dawnReady = ref.watch(
      gameProvider.select((m) => Economy.canDawn(m.game!)),
    );
    final claim = ref.watch(gameProvider.select((m) => Claimables.of(m.game!)));
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowDialog());
    final tabs = [
      const TownTab(),
      const UpgradesTab(),
      const HelpersTab(),
      const DawnTab(),
      const ShopTab(),
    ];
    // Back on another tab returns to the Town first; from the Town it
    // leaves the app as usual (the game saves on pause).
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) c.setTab(0);
      },
      // Tablets zoom the whole screen, the town included.
      child: UiZoom(
        key: ValueKey(bold),
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                const ReadableWidth(
                  child: Column(children: [TopBar(), MurmurTicker()]),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      // The town is the heart of the game: big on the Town
                      // tab, smaller (but still alive) while shopping in other
                      // tabs. On a short window or with a big font it gives
                      // way, so the list below always keeps room.
                      final want =
                          MediaQuery.sizeOf(context).height *
                          (tab == 0 ? 0.46 : 0.22);
                      // With big text the cards need more of it.
                      final big =
                          MediaQuery.textScalerOf(context).scale(10) >= 15;
                      final room =
                          box.maxHeight *
                          (tab == 0 ? (big ? 0.45 : 0.6) : (big ? 0.3 : 0.4));
                      return Column(
                        children: [
                          AnimatedContainer(
                            duration:
                                (MediaQuery.maybeDisableAnimationsOf(context) ??
                                    false)
                                ? Duration.zero
                                : const Duration(milliseconds: 250),
                            curve: Curves.easeOutCubic,
                            height: want < room ? want : room,
                            // Lucid moments, the tide gauge and reveals float
                            // above the town in their own layer.
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: TownScene(
                                    animate: widget.animateScene,
                                  ),
                                ),
                                const Positioned.fill(child: HomeOverlay()),
                              ],
                            ),
                          ),
                          Expanded(
                            child: DecoratedBox(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Palette.skyBottom, Palette.skyTop],
                                ),
                              ),
                              child: ReadableWidth(child: tabs[tab]),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const TutorialBanner(),
              ],
            ),
          ),
          // Labels of five tabs share the width: bigger text would wrap
          // ("Upgrade/s") and overflow the bar, so it grows only where there
          // is room.
          bottomNavigationBar: MediaQuery.withClampedTextScaling(
            maxScaleFactor: MediaQuery.sizeOf(context).width < 400 ? 1.0 : 1.3,
            child: NavigationBar(
              key: const Key('nav'),
              selectedIndex: tab,
              backgroundColor: Palette.card,
              indicatorColor: Palette.moonGold.withValues(alpha: 0.35),
              height: 64,
              onDestinationSelected: c.setTab,
              destinations: [
                NavigationDestination(
                  icon: CountBadge(
                    count: claim.commissions,
                    child: const Icon(Icons.nights_stay_rounded),
                  ),
                  label: 'Town',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.auto_awesome_rounded),
                  label: 'Upgrades',
                ),
                NavigationDestination(
                  icon: CountBadge(
                    count: claim.cardsReady,
                    child: const Icon(Icons.bedtime_rounded),
                  ),
                  label: 'Helpers',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: dawnReady,
                    smallSize: 8,
                    child: const Icon(Icons.wb_twilight_rounded),
                  ),
                  label: 'Dawn',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.storefront_rounded),
                  label: 'Shop',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Closes its dialog when the model no longer wants it shown.
class _AutoClose extends ConsumerWidget {
  const _AutoClose({required this.stillWanted, required this.child});

  final bool Function(AppModel) stillWanted;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AppModel>(gameProvider, (_, next) {
      final route = ModalRoute.of(context);
      if (!stillWanted(next) && route != null && route.isCurrent) {
        Navigator.of(context).pop();
      }
    });
    return child;
  }
}

/// Shown while the save loads.
class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Dreamloom',
            style: baloo(36, weight: 800, color: Palette.moonGold),
          ),
          const SizedBox(height: 12),
          Text(
            'The town is drifting off…',
            style: baloo(14, color: Palette.textDim),
          ),
        ],
      ),
    ),
  );
}
