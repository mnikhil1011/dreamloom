import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/social_controller.dart';
import '../../app/theme.dart';
import '../../config/stations.dart';
import '../../game/engine/social.dart';
import '../../game/model/game_state.dart';
import '../../services/social_service.dart';
import '../home/sprite_source.dart';
import '../home/station_cards.dart';
import '../home/town_map.dart';
import '../home/world_home.dart';
import '../islands/island_art.dart';
import '../widgets/calm_route.dart';
import '../widgets/common.dart';
import '../widgets/fly.dart';
import '../widgets/town_backdrop.dart';
import '../widgets/txt.dart';
import '../widgets/ui_zoom.dart';
import '../world/sprite_bank.dart';
import '../world/world_camera.dart';
import '../world/world_view.dart';
import 'player_look.dart';

/// A friend's town, drawn like your own but only to look at: walk about,
/// leave a sparkle, water the tree.
class VisitScreen extends ConsumerStatefulWidget {
  const VisitScreen(this.who, {super.key});

  final PlayerCard who;

  static Future<void> open(BuildContext context, PlayerCard who) =>
      Navigator.of(
        context,
      ).push(CalmRoute<void>(builder: (_) => UiZoom(child: VisitScreen(who))));

  @override
  ConsumerState<VisitScreen> createState() => _VisitScreenState();
}

class _VisitScreenState extends ConsumerState<VisitScreen> {
  final _town = TownScene();
  final _camera = WorldCamera(
    centre: TownMap.home,
    bounds: TownMap.bounds,
    home: TownMap.home,
  );
  SpriteBank? _bank;

  /// Loaded here (the town was not on screen), so freed here.
  bool _ownBank = false;
  TownVisit? _visit;
  GameState? _game;
  bool _failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    final visit = await ref.read(socialProvider.notifier).visit(widget.who.uid);
    if (!mounted) return;
    if (visit == null) {
      setState(() => _failed = true);
      return;
    }
    final game = SocialRules.townFrom(visit.town);
    if (game != null && _bank == null) {
      try {
        final shared = WorldHomeState.sharedBank;
        _bank = shared ?? await ref.read(spriteBankLoaderProvider)();
        _ownBank = shared == null;
      } catch (e) {
        debugPrint('Visit: pictures failed to load: $e');
        if (mounted) setState(() => _failed = true);
        return;
      }
      if (!mounted) {
        if (_ownBank) _bank?.dispose();
        return;
      }
      _town.manifest = _bank!.manifest;
      _town.sync(game, ref.read(gameProvider.notifier).now);
    }
    setState(() {
      _visit = visit;
      _game = game;
    });
  }

  @override
  void dispose() {
    if (_ownBank) _bank?.dispose();
    _camera.dispose();
    super.dispose();
  }

  Future<void> _do(
    BuildContext from,
    String icon,
    Future<bool> Function() call,
    TownVisit Function(TownVisit) after,
  ) async {
    if (_busy) return;
    final overlay = context;
    final box = from.findRenderObject()! as RenderBox;
    final at = box.localToGlobal(box.size.center(Offset.zero));
    setState(() => _busy = true);
    final ok = await call();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _visit = after(_visit!);
    });
    if (ok && overlay.mounted) flyToCounter(overlay, icon: icon, from: at);
    if (!ok) {
      ref.read(gameProvider.notifier).say(SocialController.noServer);
    }
  }

  /// The look and level of what was tapped.
  void _tap(WorldHit hit) {
    final g = _game;
    if (g == null || hit is! SpriteHit) return;
    final line = _nameOf(g, hit.sprite.id);
    if (line == null) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 96),
          content: Txt(line, textAlign: TextAlign.center, style: baloo(15)),
        ),
      );
  }

  static String? _nameOf(GameState g, String id) {
    for (var i = 0; i < g.looms.length; i++) {
      if (id == TownMap.stationSprite(StationId.looms, loom: i)) {
        final level = g.looms[i].level;
        return level == 0
            ? null
            : tr('{0}, level {1}', [
                tr(stationName(g, StationRef(StationId.looms, loom: i))),
                level,
              ]);
      }
    }
    for (final s in StationId.values) {
      if (s == StationId.looms || TownMap.stationSprite(s) != id) continue;
      final level = g.station(s).level;
      final name = tr(stationName(g, StationRef(s)));
      return level > 0 ? tr('{0}, level {1}', [name, level]) : name;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final v = _visit;
    final bank = _bank;
    final pad = MediaQuery.paddingOf(context);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final c = ref.read(socialProvider.notifier);
    return Scaffold(
      key: const Key('visit'),
      backgroundColor: Palette.skyTop,
      body: Stack(
        children: [
          Positioned.fill(
            child: v != null && _game != null && bank != null
                ? WorldView(
                    scene: _town.scene,
                    bank: bank,
                    camera: _camera,
                    onTap: _tap,
                    halfRate: ref.watch(
                      gameProvider.select(
                        (m) => m.game?.settings.batterySaver ?? false,
                      ),
                    ),
                    frozenTime: still ? 2.3 : null,
                    semanticLabel: tr('The town of {0}', [widget.who.name]),
                  )
                : TownBackdrop(
                    message: _failed
                        ? 'The way there is dark. No connection?'
                        : v == null
                        ? 'Walking over…'
                        : 'Their town is still asleep. Come back soon!',
                    onRetry: _failed ? _load : null,
                  ),
          ),
          Positioned(
            left: 12,
            right: 12,
            top: pad.top + 8,
            child: _Plate(
              child: Row(
                children: [
                  PlayerFace(widget.who.avatar, size: 48),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.who.name,
                          style: baloo(17, weight: 800, height: 1.15),
                        ),
                        Row(
                          children: [
                            Flexible(child: Hearts(widget.who.points)),
                            if (v != null && v.sparkles > 0) ...[
                              const SizedBox(width: 10),
                              const Icon(
                                Icons.auto_awesome_rounded,
                                size: 16,
                                color: Palette.moonGold,
                              ),
                              Txt(
                                ' ${v.sparkles}',
                                key: const Key('visit-sparkles'),
                                style: baloo(14, weight: 800),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('visit-home'),
                    tooltip: tr('Back home'),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded, color: Palette.text),
                  ),
                ],
              ),
            ),
          ),
          if (v != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: pad.bottom + 14,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Builder(
                    builder: (context) => PopButton(
                      key: const Key('visit-sparkle'),
                      onPressed: v.sparkled || _busy
                          ? null
                          : () => _do(
                              context,
                              'cur_star',
                              () => c.sparkle(widget.who.uid),
                              (v) => TownVisit(
                                card: v.card,
                                town: v.town,
                                sparkles: v.sparkles + 1,
                                sparkled: true,
                                watered: v.watered,
                              ),
                            ),
                      child: Txt(v.sparkled ? 'Sparkled!' : 'Leave a sparkle'),
                    ),
                  ),
                  Builder(
                    builder: (context) => PopButton(
                      key: const Key('visit-water'),
                      onPressed: v.watered || _busy
                          ? null
                          : () => _do(
                              context,
                              'cur_dreamlight',
                              () => c.water(widget.who.uid),
                              (v) => TownVisit(
                                card: v.card,
                                town: v.town,
                                sparkles: v.sparkles,
                                sparkled: v.sparkled,
                                watered: true,
                              ),
                            ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const IslandPic('menu_tree', height: 24),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Txt(
                              v.watered ? 'Tree watered!' : 'Water the tree',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Plate extends StatelessWidget {
  const _Plate({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
    decoration: BoxDecoration(
      color: const Color(0xE617143E),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Palette.windowGlow.withValues(alpha: 0.35)),
    ),
    child: child,
  );
}
