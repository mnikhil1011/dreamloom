import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'night_pass_sheet.dart';
import 'journal_sheet.dart';
import '../islands/island_art.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/roster.dart';
import '../../game/engine/offers.dart';
import '../widgets/town_backdrop.dart';
import '../widgets/common.dart';
import '../widgets/home_overlay.dart';
import '../bedtime/bedtime_sheet.dart';
import '../homecoming/homecoming_ui.dart';
import '../nights/night_layer.dart';
import '../week/week_button.dart';
import '../home/flow_strip.dart';
import '../shop/earn_buttons.dart';
import '../home/hud.dart';
import '../widgets/top_bar.dart';
import '../widgets/ui_zoom.dart';
import '../islands/island_page.dart';
import '../islands/travel.dart';
import '../guide/luma_bubble.dart';
import '../home/calm.dart';
import '../home/home_controller.dart';
import '../home/luma_guide.dart';
import '../home/station_cards.dart';
import '../home/world_home.dart';
import 'dialogs.dart';
import 'diary_sheet.dart';
import 'tabs.dart';
import '../widgets/town_dock.dart';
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

  /// The Town Level just reached: its glow plays once; 0 for none.
  int _newLevel = 0;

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
    _answering?.remove();
    home.dispose();
    super.dispose();
  }

  /// Shows whichever pop-up the model asks for, one at a time: the daily
  /// chest, then the question about notifications. (Welcome back plays on the map.)
  void _maybeShowDialog() {
    if (_dialogOpen || !mounted) return;
    _quiet();
    // Not over a dive, a minigame or an open sheet: it waits for the way back.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    // Always read the current model: a captured snapshot could be stale
    // and reopen a pop-up that was just dismissed.
    final m = ref.read(gameProvider);
    final now = ref.read(gameProvider.notifier).now;
    Widget? dialog;
    final c = ref.read(gameProvider.notifier);
    if (m.welcomeBack != null) {
      // One welcome at a time: the rest comes while playing.
      _nextCardAt = c.steps + 2;
      return;
    }
    if (c.steps < _nextCardAt) return;
    if (m.game?.homecoming.waiting ?? false) {
      dialog = const HomecomingDialog();
    } else if (m.game?.growth.letter ?? false) {
      dialog = const TownLetter();
    } else if (m.showChest) {
      dialog = ChestDialog(now: now);
    } else if (m.game != null && FlowDialog.due(m.game!)) {
      dialog = const FlowDialog();
    } else if (m.diaryPage >= 0) {
      dialog = DiaryPageDialog(page: m.diaryPage);
    } else if (m.askNudges) {
      dialog = const NudgeDialog();
    }
    if (dialog == null) return;
    _dialogOpen = true;
    final shown = dialog;
    showDialog<void>(
      context: context,
      builder: (_) => UiZoom(
        child: PopScope(
          // Back answers the pop-up instead of just hiding it (it would come
          // straight back, as the model still wants it): the chest waits
          // for later, the notifications stay off.
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            switch (shown) {
              case HomecomingDialog():
                c.openHomecoming();
              case TownLetter():
                c.readLetter();
              case ChestDialog():
                c.dismissChest();
              case FlowDialog():
                c.markHint(FlowDialog.hint);
              case DiaryPageDialog():
                c.closeDiary();
              default:
                unawaited(c.answerNudges(yes: false));
            }
          },
          child: _AutoClose(
            stillWanted: (m) => switch (shown) {
              HomecomingDialog() => m.game?.homecoming.waiting ?? false,
              TownLetter() => m.game?.growth.letter ?? false,
              ChestDialog() => m.showChest,
              FlowDialog() => m.game != null && FlowDialog.due(m.game!),
              DiaryPageDialog() => m.diaryPage >= 0,
              _ => m.askNudges,
            },
            child: shown,
          ),
        ),
      ),
    ).then((_) {
      _dialogOpen = false;
      _nextCardAt = c.steps + 1;
      if (mounted) _maybeShowDialog();
    });
  }

  /// Cards wait until the player has done this much (GameController.steps):
  /// one, then something to do, then the next (1.9).
  int _nextCardAt = 0;

  /// Tells the controller whether the town is there with nothing over it.
  void _quiet() {
    final m = ref.read(gameProvider);
    final c = ref.read(gameProvider.notifier);
    c.quietMoment(
      ModalRoute.of(context)?.isCurrent != false &&
          m.tab == 0 &&
          m.game?.islands.place == null &&
          m.welcomeBack == null &&
          !m.showChest &&
          !(m.game?.homecoming.waiting ?? false) &&
          !m.askNudges &&
          m.diaryPage < 0 &&
          home.selected == null &&
          (m.game == null || OfferRules.showing(m.game!, null, c.now) == null),
    );
  }

  OverlayEntry? _answering;

  /// An answer to something done on an open page goes on top of that page: a
  /// message at the bottom of the town would be hidden behind it.
  void _answer(String text) {
    _answering?.remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => UiZoom(
        child: _Answer(
          key: ObjectKey(entry),
          text: text,
          onDone: () {
            if (_answering != entry) return;
            entry.remove();
            _answering = null;
          },
        ),
      ),
    );
    _answering = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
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
    // Clear of an open offer: its buttons sit where messages come in.
    final model = ref.read(gameProvider);
    final offer =
        model.tab == 0 &&
        model.game != null &&
        OfferRules.showing(
              model.game!,
              null,
              ref.read(gameProvider.notifier).now,
            ) !=
            null;
    m
        .showSnackBar(
          SnackBar(
            duration: Duration(milliseconds: _toasts > 1 ? 1800 : 2800),
            content: content,
            margin: EdgeInsets.fromLTRB(15, 5, 15, offer ? 200 : 10),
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
        if (next.messageAnswers &&
            !(ModalRoute.of(context)?.isCurrent ?? true)) {
          _answer(next.message!);
        } else {
          _toast(Txt(next.message!));
        }
      }
      if (next.followed != prev?.followed && !_dialogOpen) {
        // Sheets close; a dive or a minigame goes on, and so does a card
        // the home itself is showing.
        Navigator.of(context)
            .popUntil((r) => r.isFirst || r is! PopupRoute<Object?>);
        home.select(null);
      }
      final before = prev?.game?.growth.level;
      final level = next.game?.growth.level ?? 0;
      if (before != null && level > before) {
        setState(() => _newLevel = level);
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
      final opens = ref.read(mapRequestProvider.notifier).opens;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final town = home.worldHomeKey.currentState;
        opens ? town?.goTo(r) : town?.showStation(r);
      });
    });
    final tab = ref.watch(gameProvider.select((m) => m.tab));
    final c = ref.read(gameProvider.notifier);
    // "Bold text" changes every baloo() style, so a change rebuilds the
    // whole screen (the key) rather than only the widgets that ask.
    final bold = MediaQuery.boldTextOf(context);
    BoldText.sync(bold);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowDialog());
    final tabs = <Widget>[
      const SizedBox.shrink(),
      const UpgradesTab(),
      const HelpersTab(),
      const BuildTab(),
      const ShopTab(),
    ];
    // On an island its page covers the town, which stops drawing.
    final place = ref.watch(gameProvider.select((m) => m.game!.islands.place));
    final onTown = tab == 0 && place == null;
    final learning = ref.watch(
      gameProvider.select((m) => Calm.learning(m.game!)),
    );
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
            extendBody: true,
            body: Stack(
              children: [
                // The Journal and the pass open with their pictures there.
                // Positioned: a plain child would size the whole Stack.
                const Positioned(
                  left: 0,
                  top: 0,
                  child: KeepPics([
                    ...JournalSheet.pics,
                    ...NightPassSheet.pics,
                  ]),
                ),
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
                // The list fades out below the dock.
                if (!onTown && place == null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: MediaQuery.paddingOf(context).bottom + 110,
                    child: const IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0, 0.4, 1],
                            colors: [
                              Color(0x002F2468),
                              Color(0xF22F2468),
                              Color(0xFF2F2468),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                // Under the bars, so its light never dims the numbers.
                if (onTown) Positioned.fill(child: NightLayer(home: home)),
                if (onTown) Positioned.fill(child: HomecomingLayer(home: home)),
                if (onTown) Positioned.fill(child: BedtimeLayer(home: home)),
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
                                  // Lying down, an open card needs it all.
                                  if (onTown)
                                    ListenableBuilder(
                                      listenable: home,
                                      builder: (context, _) =>
                                          home.selected != null &&
                                              MediaQuery.sizeOf(context)
                                                      .height <
                                                  500
                                          ? const SizedBox.shrink()
                                          : const FlowStrip(),
                                    ),
                                  if (onTown && !learning)
                                    MissionBar(home: home),
                                ],
                              ),
                            ),
                          ),
                          // What earns, right under the bars; an open card
                          // needs the room.
                          if (onTown)
                            ListenableBuilder(
                              listenable: home,
                              builder: (_, _) => home.selected != null
                                  ? const SizedBox.shrink()
                                  : Align(
                                      alignment: Alignment.centerRight,
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          top: 4,
                                          right: 4,
                                        ),
                                        child: Flex(
                                          // Lying down there is no room
                                          // for a second row.
                                          direction:
                                              MediaQuery.sizeOf(context)
                                                      .height <
                                                  500
                                              ? Axis.horizontal
                                              : Axis.vertical,
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: const [
                                            EarnButtons(),
                                            WeekButton(),
                                          ],
                                        ),
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (place != null)
                  Positioned.fill(
                    child: IslandPage(key: ValueKey(place), id: place),
                  ),
                Positioned.fill(
                  top: FlowStrip.hud + MediaQuery.paddingOf(context).top,
                  bottom: 0,
                  child: HomeOverlay(home: home, town: onTown),
                ),
                if (_newLevel > 0)
                  // The key is on the layer itself: layers before it come and
                  // go with tabs and islands, and must not start it anew.
                  Positioned.fill(
                    key: ValueKey('level-glow-$_newLevel'),
                    child: LevelGlow(
                      level: _newLevel,
                      onDone: () => setState(() => _newLevel = 0),
                    ),
                  ),
              ],
            ),
            // It floats: the map runs on below it.
            bottomNavigationBar: place != null
                ? null
                : TownDock(home: home, tab: tab),
          ),
        ),
      ),
    );
  }
}

/// A new Town Level (1.9): a golden glow rises, says the level and what it
/// opens, and is gone in two seconds. Taps go through it.
class LevelGlow extends StatefulWidget {
  const LevelGlow({super.key, required this.level, required this.onDone});

  final int level;

  /// It is over: the layer goes.
  final VoidCallback onDone;

  @override
  State<LevelGlow> createState() => _LevelGlowState();
}

class _LevelGlowState extends State<LevelGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2200),
      )..addStatusListener((s) {
        if (s.isCompleted) widget.onDone();
      });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_a.status == AnimationStatus.dismissed) {
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduce) {
        // Not while the tree is being built.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onDone();
        });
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

  Widget _news() {
    final opens = Roster.all
        .where((b) => b.level == widget.level)
        .map((b) => tr(b.name))
        .firstOrNull;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xE62F2468),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Palette.moonGold, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Txt(
            tr('Town Level {0}!', [widget.level]),
            style: baloo(26, weight: 800, color: Palette.moonGold),
          ),
          if (opens != null)
            Txt(tr('New: {0}', [opens]), style: baloo(17, weight: 700)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _a,
      builder: (context, _) {
        final t = _a.value;
        if (t >= 1) return const SizedBox.shrink();
        // Rises for the first 25%, glows, then fades.
        final rise = Curves.easeOutCubic.transform((t / 0.25).clamp(0, 1));
        final fade = t < 0.7 ? 1.0 : 1 - (t - 0.7) / 0.3;
        return Opacity(
          key: const Key('level-glow'),
          opacity: fade.clamp(0.0, 1.0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                stops: [0, 0.35 * rise + 0.05, 0.8 * rise + 0.1],
                colors: const [
                  Color(0x99FFC46B),
                  Color(0x44FF9FC8),
                  Color(0x00FFD9A0),
                ],
              ),
            ),
            child: Align(
              alignment: const Alignment(0, -0.2),
              child: Opacity(
                opacity: rise,
                child: Transform.scale(scale: 0.7 + 0.3 * rise, child: _news()),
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

/// A short line at the top of the screen, clear of the keyboard and of the
/// text box somebody types in. It leaves by itself, or with a tap.
class _Answer extends StatefulWidget {
  const _Answer({super.key, required this.text, required this.onDone});

  final String text;
  final VoidCallback onDone;

  @override
  State<_Answer> createState() => _AnswerState();
}

class _AnswerState extends State<_Answer> {
  late final Timer _leave;

  @override
  void initState() {
    super.initState();
    _leave = Timer(const Duration(milliseconds: 2800), widget.onDone);
  }

  @override
  void dispose() {
    _leave.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 8, 15, 8),
        child: Semantics(
          liveRegion: true,
          child: Material(
            color: Palette.cardHigh,
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Palette.moonGold),
            ),
            child: InkWell(
              onTap: widget.onDone,
              customBorder: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Txt(widget.text, style: baloo(14)),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
