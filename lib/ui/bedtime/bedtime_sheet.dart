import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../home/flow_strip.dart';
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/bedtime.dart';
import '../../config/roster.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../guide/luma_bubble.dart';
import '../guide/luma_lessons.dart';
import '../home/calm.dart';
import '../home/home_controller.dart';
import '../islands/island_art.dart';
import '../widgets/bounce.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'postcard_view.dart';

/// The picture that stands for a kind of building.
String dreamPicture(BuildGroup g) => switch (g) {
  BuildGroup.homes => 'village/village_cottage_a',
  BuildGroup.gather => 'showpieces/moon_well_t2',
  BuildGroup.weave => 'showpieces/loom_workshop_t2',
  BuildGroup.deliver => 'showpieces/dream_post_t2',
  BuildGroup.fun => 'showpieces/moon_gate_2',
  BuildGroup.helpers => 'hill/observatory_open',
};

/// Tuck the town in with one of three dreams; open it in the morning.
class BedtimeSheet extends ConsumerStatefulWidget {
  const BedtimeSheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const BedtimeSheet());

  @override
  ConsumerState<BedtimeSheet> createState() => _BedtimeSheetState();
}

class _BedtimeSheetState extends ConsumerState<BedtimeSheet> {
  final GlobalKey _card = GlobalKey();

  /// Dreamlight found just now: the postcard is on show.
  double? _found;

  /// An older postcard, from the album.
  int? _shown;
  bool _canPin = false;
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Shows postcard [at] of the album, or none. It comes at the top, which
  /// on a small phone may be scrolled away.
  void _show([int? at]) {
    setState(() {
      _found = null;
      _shown = at;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void initState() {
    super.initState();
    unawaited(
      ref.read(gameProvider.notifier).canPinWidget().then((yes) {
        if (mounted && yes) setState(() => _canPin = true);
      }),
    );
  }

  Future<void> _share() async {
    final box = _card.currentContext?.findRenderObject();
    if (box is! RenderRepaintBoundary) return;
    final c = ref.read(gameProvider.notifier);
    final image = await box.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) return;
    await c.sharePostcard(data.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = c.now;
    final cards = g.bedtime.cards;
    final show = _shown ?? (_found != null ? cards.length - 1 : null);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Bedtime dream'),
        Flexible(
          child: ListView(
            key: const Key('bed-sheet'),
            controller: _scroll,
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 12),
            children: [
              if (show != null && show >= 0 && show < cards.length)
                ..._postcard(g, show)
              else if (BedtimeRules.ready(g, now))
                ..._sleeping(c)
              else
                ..._choose(c, g, now),
              if (cards.isNotEmpty) ...[
                const SizedBox(height: 16),
                const TileHeading('Postcards'),
                const SizedBox(height: 8),
                SizedBox(
                  height: 92,
                  child: ListView.separated(
                    key: const Key('bed-album'),
                    scrollDirection: Axis.horizontal,
                    itemCount: cards.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      // The newest first.
                      final at = cards.length - 1 - i;
                      return Semantics(
                        button: true,
                        label: tr(Bedtime.dreams[cards[at].dream]!.$1),
                        excludeSemantics: true,
                        child: Bounce(
                          key: Key('bed-card-$at'),
                          onTap: () => _show(at),
                          child: PostcardView(
                            card: cards[at],
                            g: g,
                            mini: true,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _say(String text, {Key? key}) => Txt(
    text,
    key: key,
    textAlign: TextAlign.center,
    style: baloo(17, weight: 700),
  );

  /// The morning: the dream is there, one tap opens it.
  List<Widget> _sleeping(GameController c) => [
    const Center(child: LumaPortrait(size: 110, mood: LumaMood.happy)),
    const SizedBox(height: 8),
    _say('Good morning! The town had a dream.'),
    const SizedBox(height: 12),
    Center(
      child: PopButton(
        key: const Key('bed-open'),
        minWidth: 180,
        maxWidth: 260,
        onPressed: () {
          final found = c.openDream();
          if (found != null) setState(() => _found = found);
        },
        child: const Txt('Open it'),
      ),
    ),
  ];

  List<Widget> _postcard(GameState g, int at) {
    final card = g.bedtime.cards[at];
    final fresh = _shown == null ? _found : null;
    return [
      Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 300,
            maxHeight: MediaQuery.sizeOf(context).height * 0.46,
          ),
          child: RepaintBoundary(
            key: _card,
            child: PostcardView(
              key: const Key('bed-postcard'),
              card: card,
              g: g,
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      if (fresh != null) ...[
        Wrap(
          key: const Key('bed-found'),
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 4,
          children: [
            _Found('cur_dreamlight', '+${Economy.format(fresh, g)}'),
            const _Found('cur_shard', '+${Bedtime.shards}'),
          ],
        ),
        const SizedBox(height: 6),
        _Today(card.dream),
        const SizedBox(height: 10),
      ],
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          PopButton(
            key: const Key('bed-share'),
            outline: true,
            minWidth: 120,
            onPressed: () => unawaited(_share()),
            child: const Txt('Share'),
          ),
          PopButton(
            key: const Key('bed-done'),
            minWidth: 120,
            onPressed: _show,
            child: const Txt('Keep it'),
          ),
        ],
      ),
    ];
  }

  List<Widget> _choose(GameController c, GameState g, DateTime now) {
    final tucked = BedtimeRules.tucked(g, now);
    final today = BedtimeRules.favour(g);
    return [
      if (today != null) ...[_Today(today), const SizedBox(height: 12)],
      _say(
        tucked
            ? 'Sleep tight! Open it in the morning.'
            : 'What shall the town dream of tonight?',
        key: Key(tucked ? 'bed-tucked' : 'bed-ask'),
      ),
      const SizedBox(height: 10),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, d) in BedtimeRules.offered(g, now).indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: _DreamCard(
                key: Key('bed-pick-${d.name}'),
                dream: d,
                picked: g.bedtime.dream == d,
                onTap: () => c.pickDream(d),
              ),
            ),
          ],
        ],
      ),
      if (tucked && _canPin) ...[
        const SizedBox(height: 14),
        Center(
          child: PopButton(
            key: const Key('bed-widget'),
            outline: true,
            minWidth: 220,
            maxWidth: 340,
            onPressed: c.pinWidget,
            child: const Txt('Dream jar on my home screen'),
          ),
        ),
      ],
    ];
  }
}

class _Found extends StatelessWidget {
  const _Found(this.icon, this.text);

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      GameIcon(icon, size: 26),
      const SizedBox(width: 5),
      Txt(text, style: baloo(19, weight: 800, color: Palette.moonGold)),
    ],
  );
}

/// What the dream of today does.
class _Today extends StatelessWidget {
  const _Today(this.dream);

  final BuildGroup dream;

  @override
  Widget build(BuildContext context) => Txt(
    tr('Today: +{0}% dreamlight. Builds faster: {1}', [
      ((Bedtime.income - 1) * 100).round(),
      tr(dream.label),
    ]),
    key: const Key('bed-today'),
    textAlign: TextAlign.center,
    style: baloo(16, weight: 800, color: Palette.moonGold),
  );
}

class _DreamCard extends StatelessWidget {
  const _DreamCard({
    super.key,
    required this.dream,
    required this.picked,
    required this.onTap,
  });

  final BuildGroup dream;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (sky, _) = dreamColors(dream);
    return Semantics(
      button: true,
      selected: picked,
      label: tr(Bedtime.dreams[dream]!.$1),
      excludeSemantics: true,
      child: Bounce(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [sky[0], Color.lerp(sky[0], sky[1], 0.75)!],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: picked ? Palette.moonGold : const Color(0x40FFFFFF),
              width: picked ? 3 : 1,
            ),
          ),
          child: Column(
            children: [
              FittedBox(child: IslandPic(dreamPicture(dream), height: 84)),
              const SizedBox(height: 4),
              // One word: smaller rather than broken in two.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Txt(
                  dream.label,
                  softWrap: false,
                  style: baloo(16, weight: 800),
                ),
              ),
              SizedBox(
                height: 24,
                child: picked
                    ? const Icon(
                        Icons.nightlight_round,
                        color: Palette.moonGold,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Over the town, only when there is something to do: in the morning the
/// dream to open, in the evening the town to tuck in.
class BedtimeLayer extends ConsumerWidget {
  const BedtimeLayer({super.key, required this.home});

  final HomeController home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final v = ref.watch(
      gameProvider.select((m) {
        final g = m.game;
        if (g == null || m.welcomeBack != null || Calm.learning(g)) return null;
        final now = c.now;
        final ready = BedtimeRules.ready(g, now);
        if (!ready &&
            !(Bedtime.isEvening(now) && BedtimeRules.canPick(g, now))) {
          return null;
        }
        final above =
            (NightRules.running(g, now) != null ? 1 : 0) +
            (HomecomingRules.mission(g) != null || g.homecoming.glow > 0
                ? 1
                : 0);
        // Two round buttons are enough: the Journal has it too.
        return above > 1 ? null : (ready: ready, above: above);
      }),
    );
    if (v == null) return const SizedBox.shrink();
    final pad = MediaQuery.paddingOf(context);
    return ListenableBuilder(
      listenable: home,
      builder: (context, child) =>
          home.selected != null ? const SizedBox.shrink() : child!,
      child: Stack(
        children: [
          Positioned(
            left: 8 + pad.left,
            top: pad.top + FlowStrip.hud + 44 + v.above * 92,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Semantics(
                button: true,
                label: v.ready
                    ? tr('Open last night’s dream')
                    : tr('Pick a dream for tonight'),
                excludeSemantics: true,
                child: Bounce(
                  key: const Key('bed-button'),
                  onTap: () => unawaited(BedtimeSheet.open(context)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xF02F2468),
                          border: Border.all(color: Palette.moonGold, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Palette.moonGold.withValues(
                                alpha: v.ready ? 0.7 : 0.3,
                              ),
                              blurRadius: v.ready ? 16 : 8,
                            ),
                          ],
                        ),
                        child: Icon(
                          v.ready
                              ? Icons.wb_twilight_rounded
                              : Icons.bedtime_rounded,
                          size: 30,
                          color: Palette.moonGold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xE62F2468),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Txt(
                            v.ready ? tr('Open!') : tr('Bedtime'),
                            style: baloo(
                              14,
                              weight: 800,
                              color: Palette.moonGold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
