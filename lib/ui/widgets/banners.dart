import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../home/calm.dart';
import '../screens/collections_sheet.dart';
import '../screens/journal_sheet.dart';
import 'common.dart';
import 'content_widgets.dart';
import 'txt.dart';

/// One piece of news. [id] is its widget's key; the same id twice in a row
/// replaces the one still waiting.
@immutable
class News {
  const News(
    this.id,
    this.text, {
    this.answer = false,
    this.life = const Duration(milliseconds: 2800),
  });

  final String id;

  /// Already in the player's language.
  final String text;

  /// An answer to something just tapped: it goes before other news.
  final bool answer;
  final Duration life;
}

/// The news of the town, one at a time (2.0): everything that wants to say
/// something waits its turn here, so two banners never show at once.
class NewsQueue extends Notifier<List<News>> {
  /// Waiting at most: what is older is no news any more.
  static const int most = 3;

  @override
  List<News> build() => const [];

  void say(News n) {
    final rest = [
      for (final x in state)
        if (x.id != n.id || x.answer && x.text != n.text) x,
    ];
    if (n.answer) {
      // After the answers already waiting, before everything else.
      final at = rest.takeWhile((x) => x.answer).length;
      rest.insert(at, n);
    } else {
      rest.add(n);
    }
    state = rest.length > most
        ? n.answer
              ? rest.sublist(0, most)
              : rest.sublist(rest.length - most)
        : rest;
  }

  News? take() {
    if (state.isEmpty) return null;
    final first = state.first;
    state = state.sublist(1);
    return first;
  }

  void clear() => state = const [];
}

final newsProvider = NotifierProvider<NewsQueue, List<News>>(NewsQueue.new);

/// Something bigger has the stage: Luma's finger, or a new Town Level.
/// Holders by name; news waits while there is any.
class NewsHold extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void hold(String who, {required bool on}) {
    if (state.contains(who) == on) return;
    state = on ? {...state, who} : ({...state}..remove(who));
  }
}

final newsHoldProvider = NotifierProvider<NewsHold, Set<String>>(NewsHold.new);

/// Where the news shows: under the bars, one banner at a time. It takes from
/// [newsProvider], from the cards and dreams just won, and from the
/// achievements that can be claimed.
class NewsBanner extends ConsumerStatefulWidget {
  const NewsBanner({super.key});

  static const Duration revealFor = Duration(milliseconds: 3200);
  static const Duration achievementFor = Duration(milliseconds: 3500);

  @override
  ConsumerState<NewsBanner> createState() => _NewsBannerState();
}

class _NewsBannerState extends ConsumerState<NewsBanner> {
  Widget? _now;

  /// The one showing is [Reveal]s first: it is taken off when done.
  bool _reveal = false;
  bool _answer = false;
  VoidCallback? _tap;
  Timer? _timer;
  int _serial = 0;

  /// Claimable achievements already announced (or there at launch).
  late Set<String> _known;
  List<AchievementDef> _fresh = const [];

  @override
  void initState() {
    super.initState();
    _known = _claimable(ref.read(gameProvider).game!);
    _later();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static Set<String> _claimable(GameState g) => {
    for (final a in Engine.claimableAchievements(g)) a.id,
  };

  void _onCount(int? before, int after) {
    if (before == null || after <= before) {
      if (after < (before ?? 0)) {
        _known = _claimable(ref.read(gameProvider).game!);
      }
      return;
    }
    final g = ref.read(gameProvider).game!;
    final now = Engine.claimableAchievements(g);
    final fresh = [
      for (final a in now)
        if (!_known.contains(a.id)) a,
    ];
    _known = {for (final a in now) a.id};
    // At first they wait in the Journal: nothing talks over Luma.
    if (fresh.isEmpty || !Calm.news(g)) return;
    _fresh = fresh;
    _later();
  }

  bool _asked = false;

  /// After this frame: providers must not change while the tree is built.
  void _later() {
    if (_asked) return;
    _asked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _asked = false;
      if (mounted) _next();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _show(Widget w, Duration life, {VoidCallback? tap}) {
    _timer?.cancel();
    _timer = Timer(life, _over);
    setState(() {
      _serial++;
      _now = w;
      _tap = tap;
    });
  }

  void _over() {
    _timer?.cancel();
    if (!mounted) return;
    final reveal = _reveal;
    _reveal = false;
    _answer = false;
    setState(() {
      _now = null;
      _tap = null;
    });
    if (reveal) ref.read(gameProvider.notifier).dismissReveal();
    _later();
  }

  /// A sheet or a page is over the town: news waits behind it.
  bool _behind = false;

  void _next() {
    if (_behind) return;
    final waiting = ref.read(newsProvider);
    // An answer to a tap doesn't wait behind other news.
    final urgent = waiting.isNotEmpty && waiting.first.answer;
    if (ref.read(newsHoldProvider).isNotEmpty) {
      if (_now != null && !_answer) _over();
      if (!urgent) return;
    }
    if (_now != null) {
      if (!urgent || _answer) return;
      if (_reveal) {
        _reveal = false;
        ref.read(gameProvider.notifier).dismissReveal();
      }
    }
    if (urgent) return _news();
    final reveals = ref.read(gameProvider).reveals;
    if (reveals.isNotEmpty) {
      _reveal = true;
      return _show(_RevealCard(reveals.first), NewsBanner.revealFor);
    }
    if (_fresh.isNotEmpty) {
      final list = _fresh;
      _fresh = const [];
      return _show(
        _AchievementCard(list),
        NewsBanner.achievementFor,
        tap: () {
          _over();
          JournalSheet.open(context);
        },
      );
    }
    _news();
  }

  void _news() {
    final n = ref.read(newsProvider.notifier).take();
    if (n == null) return;
    _answer = n.answer;
    final more = ref.read(newsProvider).isNotEmpty;
    _show(_TextCard(n), more ? n.life * 0.65 : n.life, tap: _over);
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(newsProvider, (_, _) => _later())
      ..listen(newsHoldProvider, (_, _) => _later())
      ..listen(gameProvider.select((m) => m.reveals), (_, _) => _later())
      ..listen<int>(
        gameProvider.select(
          (m) => Engine.claimableAchievements(m.game!).length,
        ),
        _onCount,
      );
    final behind = !(ModalRoute.isCurrentOf(context) ?? true);
    if (_behind && !behind) _later();
    _behind = behind;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final now = _now;
    final tap = _tap;
    return AnimatedSwitcher(
      duration: Duration(milliseconds: still ? 0 : 240),
      reverseDuration: Duration.zero,
      transitionBuilder: (child, a) => SlideTransition(
        position: Tween(
          begin: const Offset(0, -0.6),
          end: Offset.zero,
        ).animate(a.drive(CurveTween(curve: Curves.easeOutBack))),
        child: FadeTransition(
          opacity: a.drive(
            Tween<double>(
              begin: 0,
              end: 1,
            ).chain(CurveTween(curve: const Interval(0, 0.7))),
          ),
          child: child,
        ),
      ),
      child: now == null
          ? const SizedBox.shrink(key: ValueKey('no-news'))
          : GestureDetector(
              key: ValueKey('news-$_serial'),
              // Those without a tap let it through to the town.
              behavior: HitTestBehavior.deferToChild,
              onTap: tap,
              child: tap == null ? IgnorePointer(child: now) : now,
            ),
    );
  }
}

/// The box all news share.
class _Card extends StatelessWidget {
  const _Card({super.key, required this.child, this.color = Palette.moonGold});

  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.25,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 360, minHeight: 48),
      padding: const EdgeInsets.fromLTRB(12, 7, 14, 7),
      decoration: BoxDecoration(
        color: Palette.card.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: color, width: 2),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 14),
        ],
      ),
      child: child,
    ),
  );
}

class _TextCard extends StatelessWidget {
  const _TextCard(this.news);

  final News news;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: _Card(
      key: Key(news.id),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Txt(
          news.text,
          textAlign: TextAlign.center,
          style: baloo(16, weight: 800, height: 1.2),
        ),
      ),
    ),
  );
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard(this.fresh);

  final List<AchievementDef> fresh;

  @override
  Widget build(BuildContext context) {
    final stars = fresh.fold<int>(0, (s, a) => s + a.stars);
    final shards = fresh.fold<int>(0, (s, a) => s + a.shards);
    final title = fresh.length == 1
        ? tr('Achievement! {0}', [fresh.single.title])
        : tr('{0} achievements!', [fresh.length]);
    return Semantics(
      key: const Key('achievement-toast'),
      button: true,
      liveRegion: true,
      label: tr('{0}. A reward waits in the Journal', [title]),
      excludeSemantics: true,
      child: _Card(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              color: Palette.moonGold,
              size: 24,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '$title '),
                    if (stars > 0) ...[
                      TextSpan(text: ' +$stars '),
                      iconSpan('cur_star', size: 14),
                    ],
                    if (shards > 0) ...[
                      TextSpan(text: ' +$shards '),
                      iconSpan('cur_shard', size: 14),
                    ],
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: baloo(15, weight: 800, height: 1.2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RevealCard extends StatelessWidget {
  const _RevealCard(this.r);

  final Reveal r;

  @override
  Widget build(BuildContext context) {
    final color = r.rarity != null
        ? rarityColor(r.rarity!)
        : switch (r.kind) {
            RevealKind.dream => Palette.aurora[2],
            RevealKind.duplicate => Palette.textDim,
            _ => Palette.moonGold,
          };
    final Widget icon = switch (r.kind) {
      RevealKind.card => Container(
        width: 40,
        height: 40,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color(r.color ?? 0xFFFFFFFF).withValues(alpha: 0.35),
          border: Border.all(color: color, width: 2),
        ),
        child: GameIcon(r.icon ?? '', size: 26),
      ),
      RevealKind.dream || RevealKind.duplicate => DreamOrb(
        color: color,
        found: true,
        size: 40,
        seed: r.serial,
      ),
      RevealKind.goal => Icon(Icons.flag_rounded, color: color, size: 32),
    };
    return _Card(
      key: Key('reveal-${r.kind.name}'),
      color: color,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  r.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: baloo(15, weight: 800, height: 1.2, color: color),
                ),
                Txt(
                  r.detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: baloo(14, height: 1.2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
