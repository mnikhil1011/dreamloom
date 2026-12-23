import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../game/engine/economy.dart';
import '../widgets/town_backdrop.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/home_overlay.dart';
import '../widgets/murmur_ticker.dart';
import '../widgets/top_bar.dart';
import '../widgets/ui_zoom.dart';
import '../guide/game_guide.dart';
import '../islands/island_page.dart';
import '../islands/travel.dart';
import '../guide/luma_bubble.dart';
import '../home/home_controller.dart';
import '../home/resources.dart';
import '../home/luma_guide.dart';
import '../home/station_cards.dart';
import '../home/world_home.dart';
import 'dialogs.dart';
import 'tabs.dart';
import '../../ui/widgets/txt.dart';

/// The one main screen: top bar, the town map (the Town tab) or the
/// current tab, and the bottom navigation, with Luma's guide over it all.
/// Pop-ups are driven by the controller's model.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.animateScene = true});

  final bool animateScene;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _dialogOpen = false;
  final home = HomeController();

  /// Bumped at each Dawn: the sunrise wash plays once per bump.
  int _dawnWash = 0;

  bool _cached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cached) return;
    _cached = true;
    // Luma's portraits are ready before any sheet shows them.
    for (final a in const [lumaPortraitAsset, lumaPortraitHappyAsset]) {
      unawaited(precacheImage(AssetImage(a), context, onError: (_, _) {}));
    }
  }

  @override
  void dispose() {
    home.dispose();
    super.dispose();
  }

  /// Shows whichever pop-up the model asks for, one at a time: the daily
  /// chest, then the nightmare bonus. (Welcome back plays on the map.)
  void _maybeShowDialog() {
    if (_dialogOpen || !mounted) return;
    // Not over a dive, a minigame or an open sheet: it waits for the way back.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    // Always read the current model: a captured snapshot could be stale
    // and reopen a pop-up that was just dismissed.
    final m = ref.read(gameProvider);
    final now = ref.read(gameProvider.notifier).now;
    Widget? dialog;
    if (m.welcomeBack != null) return;
    if (m.showChest) {
      dialog = ChestDialog(now: now);
    } else if (m.nightmareAdOffer) {
      dialog = NightmareAdDialog(now: now);
    } else if (m.askNudges) {
      dialog = const NudgeDialog();
    }
    if (dialog == null) return;
    _dialogOpen = true;
    final shown = dialog;
    final c = ref.read(gameProvider.notifier);
    showDialog<void>(
      context: context,
      builder: (_) => UiZoom(
        child: PopScope(
          // Back answers the pop-up instead of just hiding it (it would come
          // straight back, as the model still wants it): the chest waits
          // for later, the nightmare offer is declined.
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            switch (shown) {
              case ChestDialog():
                c.dismissChest();
              case NudgeDialog():
                unawaited(c.answerNudges(yes: false));
              default:
                c.dismissNightmareAd();
            }
          },
          child: _AutoClose(
            stillWanted: (m) => switch (shown) {
              ChestDialog() => m.showChest,
              NudgeDialog() => m.askNudges,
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

  int _toasts = 0;

  /// Messages wait their turn instead of cutting each other off; past two
  /// waiting, the oldest are dropped so nothing talks about old news.
  void _toast(Widget content) {
    final m = ScaffoldMessenger.of(context);
    if (_toasts >= 3) {
      m.clearSnackBars();
      _toasts = 0;
    }
    _toasts++;
    m
        .showSnackBar(
          SnackBar(
            duration: Duration(milliseconds: _toasts > 1 ? 1800 : 2800),
            content: content,
          ),
        )
        .closed
        .then((_) => _toasts = _toasts > 0 ? _toasts - 1 : 0);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AppModel>(gameProvider, (prev, next) {
      if (next.message != null &&
          next.message!.isNotEmpty &&
          next.messageId != prev?.messageId) {
        _toast(Txt(next.message!));
      }
      if (prev?.lastNightmareReward != next.lastNightmareReward &&
          next.lastNightmareReward > 0 &&
          next.game!.stats.nightmaresChased !=
              prev?.game?.stats.nightmaresChased) {
        _toast(
          Txt(
            tr('Nightmare chased away! +{0} dreamlight', [
              Economy.format(next.lastNightmareReward, next.game!),
            ]),
          ),
        );
      }
      final before = prev?.game?.dawnCount ?? 0;
      if (prev?.game != null && (next.game?.dawnCount ?? 0) > before) {
        // A new night: back to the town for the sunrise.
        home.select(null);
        home.flyTo(home.camera.home, zoom: 1);
        if (next.tab != 0) ref.read(gameProvider.notifier).setTab(0);
        setState(() => _dawnWash++);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowDialog());
    });
    ref.listen<StationRef?>(mapRequestProvider, (_, r) {
      if (r == null) return;
      ref.read(mapRequestProvider.notifier).clear();
      // Any card sheet over the list closes with it.
      Navigator.of(context).popUntil((route) => route.isFirst);
      ref.read(gameProvider.notifier)
        ..travel(null)
        ..setTab(HomeTabs.town);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => home.worldHomeKey.currentState?.showStation(r),
      );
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
    final tabs = <Widget>[
      const SizedBox.shrink(),
      const UpgradesTab(),
      const HelpersTab(),
      const DawnTab(),
      const ShopTab(),
    ];
    // On an island its page covers the town, which stops drawing.
    final place = ref.watch(gameProvider.select((m) => m.game!.islands.place));
    final onTown = tab == 0 && place == null;
    // Back steps out one layer at a time (1.5): pop-ups and sheets are
    // their own routes; then Welcome back is collected, the station card
    // closes, another tab returns to the Town, and the Town asks before
    // leaving.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        // Back on Welcome back collects it (x1), like the old pop-up.
        if (ref.read(gameProvider).welcomeBack != null) {
          unawaited(c.collectWelcomeBack(doubled: false));
        } else if (place != null) {
          unawaited(travelTo(context, ref, null));
        } else if (onTown && home.selected != null) {
          home.select(null);
        } else if (!onTown) {
          c.setTab(0);
        } else if (await confirmLeave(context)) {
          await SystemNavigator.pop();
        }
      },
      // Tablets zoom the whole screen, the town included.
      child: UiZoom(
        key: ValueKey(bold),
        child: LumaGuide(
          home: home,
          child: Scaffold(
            body: Stack(
              children: [
                // The town keeps its state on other tabs but stops
                // drawing and ticking.
                Positioned.fill(
                  child: Offstage(
                    offstage: !onTown,
                    child: TickerMode(
                      enabled: onTown,
                      child: WorldHome(
                        key: home.worldHomeKey,
                        home: home,
                        animate: widget.animateScene,
                      ),
                    ),
                  ),
                ),
                if (!onTown && place == null)
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Palette.skyBottom, Palette.skyTop],
                        ),
                      ),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 64),
                          child: ReadableWidth(
                            child: FadeInTab(
                              key: ValueKey('tab-$tab'),
                              child: tabs[tab],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (place == null)
                  Positioned(
                    left: 0,
                    top: 0,
                    right: 0,
                    child: SafeArea(
                      bottom: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Over the map, the numbers sit on a night-sky
                          // scrim so they stay readable on bright roofs.
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: onTown
                                  ? LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Palette.skyTop.withValues(alpha: 0.94),
                                        Palette.skyTop.withValues(alpha: 0.82),
                                        Palette.skyTop.withValues(alpha: 0),
                                      ],
                                      stops: const [0, 0.75, 1],
                                    )
                                  : null,
                            ),
                            child: ReadableWidth(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const TopBar(),
                                  if (onTown)
                                    const Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [FlowStrip(), GuideButton()],
                                    ),
                                ],
                              ),
                            ),
                          ),
                          // Town news: a few seconds per headline, then it
                          // folds into the goals button. Small phones skip
                          // straight to the fold.
                          if (onTown &&
                              MediaQuery.sizeOf(context).height >=
                                  MurmurTicker.minScreenHeight)
                            const ReadableWidth(child: MurmurTicker()),
                        ],
                      ),
                    ),
                  ),
                if (place != null)
                  Positioned.fill(
                    child: IslandPage(key: ValueKey(place), id: place),
                  ),
                Positioned.fill(
                  top: 96 + MediaQuery.paddingOf(context).top,
                  bottom: 0,
                  child: HomeOverlay(home: home, town: onTown),
                ),
                if (_dawnWash > 0)
                  Positioned.fill(
                    child: DawnWash(key: ValueKey('dawn-wash-$_dawnWash')),
                  ),
              ],
            ),
            // Labels of five tabs share the width: bigger text would wrap
            // ("Upgrade/s") and overflow the bar, so it grows only where
            // there is room.
            bottomNavigationBar: place != null
                ? null
                : MediaQuery.withClampedTextScaling(
                    maxScaleFactor: MediaQuery.sizeOf(context).width < 400
                        ? 1.0
                        : 1.3,
                    child: NavigationBar(
                      key: const Key('nav'),
                      selectedIndex: tab,
                      backgroundColor: Palette.card,
                      indicatorColor: Palette.moonGold.withValues(alpha: 0.35),
                      height: 64,
                      onDestinationSelected: (i) {
                        home.select(null);
                        c.setTab(i);
                      },
                      destinations: [
                        NavigationDestination(
                          key: home.navKeys[0],
                          icon: const Icon(Icons.nights_stay_rounded),
                          label: tr('Town'),
                        ),
                        NavigationDestination(
                          key: home.navKeys[1],
                          // Town orders live at the top of Upgrades.
                          icon: CountBadge(
                            count: claim.commissions,
                            child: const Icon(Icons.auto_awesome_rounded),
                          ),
                          label: tr('Upgrades'),
                        ),
                        NavigationDestination(
                          key: home.navKeys[2],
                          icon: CountBadge(
                            count: claim.cardsReady,
                            child: const Icon(Icons.bedtime_rounded),
                          ),
                          label: tr('Keepers'),
                        ),
                        NavigationDestination(
                          key: home.navKeys[3],
                          icon: Badge(
                            isLabelVisible: dawnReady,
                            smallSize: 8,
                            child: const Icon(Icons.wb_twilight_rounded),
                          ),
                          label: tr('Dawn'),
                        ),
                        NavigationDestination(
                          key: home.navKeys[4],
                          icon: const Icon(Icons.storefront_rounded),
                          label: tr('Shop'),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// The sunrise after Dawn: a warm wash rises over the town and fades.
class DawnWash extends StatefulWidget {
  const DawnWash({super.key});

  @override
  State<DawnWash> createState() => _DawnWashState();
}

class _DawnWashState extends State<DawnWash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_a.status == AnimationStatus.dismissed) {
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduce) {
        _a.value = 1;
      } else {
        _a.forward();
      }
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _a,
      builder: (context, _) {
        final t = _a.value;
        if (t >= 1) return const SizedBox.shrink();
        // Rises for the first 40%, glows, then fades.
        final rise = Curves.easeOutCubic.transform((t / 0.4).clamp(0, 1));
        final fade = t < 0.55 ? 1.0 : 1 - (t - 0.55) / 0.45;
        return Opacity(
          key: const Key('dawn-wash'),
          opacity: fade.clamp(0.0, 1.0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                stops: [0, 0.35 * rise + 0.05, 0.8 * rise + 0.1],
                colors: const [
                  Color(0xCCFFB86B),
                  Color(0x88FF8FA3),
                  Color(0x00FFD9A0),
                ],
              ),
            ),
            child: Align(
              alignment: const Alignment(0, -0.2),
              child: Opacity(
                opacity: rise,
                child: Txt(
                  'Good morning, town!',
                  style: baloo(28, weight: 800, color: Palette.text),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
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
  Widget build(BuildContext context) => const Scaffold(
    body: TownBackdrop(message: 'The town is drifting off…', title: true),
  );
}

/// A tab's content fades in over the steady night sky. No fade with
/// reduced motion.
class FadeInTab extends StatelessWidget {
  const FadeInTab({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      builder: (_, v, child) => Opacity(opacity: v, child: child),
      child: child,
    );
  }
}
