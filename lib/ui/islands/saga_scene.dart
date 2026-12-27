import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/folk.dart';
import '../../config/saga.dart';
import '../../game/engine/saga.dart';
import '../guide/luma_bubble.dart';
import '../widgets/fly.dart';
import '../widgets/txt.dart';
import 'island_art.dart';

/// One scene of the season's story (1.9): a picture in the dark, who
/// speaks, and their line. A tap goes on; Skip is always there. Under ten
/// seconds, and it can be seen again from the Dream Diary.
class SagaPage extends ConsumerStatefulWidget {
  const SagaPage(this.scene, {super.key, this.again = false});

  final SagaScene scene;

  /// Seen before: nothing is counted or paid.
  final bool again;

  /// Plays the scene that waits, if there is one.
  static Future<void> playWaiting(BuildContext context, WidgetRef ref) async {
    final scene = SagaRules.waiting(ref.read(gameProvider).game!);
    if (scene != null) await open(context, scene);
  }

  static Future<void> open(
    BuildContext context,
    SagaScene scene, {
    bool again = false,
  }) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: Duration(milliseconds: still ? 0 : 350),
        reverseTransitionDuration: Duration(milliseconds: still ? 0 : 200),
        pageBuilder: (_, _, _) => SagaPage(scene, again: again),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  ConsumerState<SagaPage> createState() => _SagaPageState();
}

class _SagaPageState extends ConsumerState<SagaPage>
    with SingleTickerProviderStateMixin {
  int _line = 0;
  bool _over = false;

  /// The picture breathes.
  late final AnimationController _air = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _air.stop();
    } else if (!_air.isAnimating) {
      unawaited(_air.repeat());
    }
  }

  @override
  void dispose() {
    _air.dispose();
    super.dispose();
  }

  void _next() {
    if (_line < widget.scene.lines.length - 1) {
      setState(() => _line++);
    } else {
      _end(skipped: false);
    }
  }

  void _end({required bool skipped}) {
    if (_over) return;
    _over = true;
    if (!widget.again) {
      final last = widget.scene == Saga.scenes.last;
      flyReward(context, stars: last ? Saga.lastGems : Saga.gems);
      ref.read(gameProvider.notifier).hearStory(skipped: skipped);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final (voice, text) = s.lines[_line];
    final last = _line == s.lines.length - 1;
    // Luma speaks from the right, everyone else from the left.
    final right = voice == Voice.luma;
    // Back skips, as everywhere: the scene is not told twice.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _end(skipped: true);
      },
      child: Material(
        key: const Key('saga'),
        type: MaterialType.transparency,
        child: Semantics(
          button: true,
          label: tr(last ? 'Close' : 'Next'),
          child: GestureDetector(
            key: const Key('saga-next'),
            behavior: HitTestBehavior.opaque,
            onTap: _next,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xF2100B30),
                    Color(0xE6221A5C),
                    Color(0xF20E0A2C),
                  ],
                ),
              ),
              child: SafeArea(
                minimum: const EdgeInsets.fromLTRB(14, 8, 14, 18),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const SizedBox(width: 72),
                            Expanded(
                              child: Txt(
                                tr('Chapter {0}', [s.chapter]),
                                textAlign: TextAlign.center,
                                style: baloo(
                                  15,
                                  weight: 700,
                                  color: Palette.textDim,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 72,
                              height: 48,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: TextButton(
                                  key: const Key('saga-skip'),
                                  onPressed: () => _end(skipped: true),
                                  child: Txt(
                                    'Skip',
                                    style: baloo(
                                      17,
                                      weight: 800,
                                      color: Palette.text,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Txt(
                          s.title,
                          textAlign: TextAlign.center,
                          style: baloo(
                            24,
                            weight: 800,
                            height: 1.15,
                            color: Palette.moonGold,
                          ),
                        ),
                        Expanded(child: _stage(s)),
                        _speech(voice, text, right: right),
                        const SizedBox(height: 8),
                        ExcludeSemantics(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var i = 0; i < s.lines.length; i++)
                                Container(
                                  width: 9,
                                  height: 9,
                                  margin: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: i <= _line
                                        ? Palette.moonGold
                                        : const Color(0x66E9DCFF),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stage(SagaScene s) => LayoutBuilder(
    builder: (context, box) {
      final h = math.min(box.maxHeight * 0.86, box.maxWidth * 0.8);
      if (h < 30) return const SizedBox.shrink();
      return Stack(
        alignment: Alignment.center,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _GlowPainter(_air),
              size: Size(box.maxWidth, box.maxHeight),
            ),
          ),
          AnimatedBuilder(
            animation: _air,
            builder: (_, child) => Transform.translate(
              offset: Offset(0, 5 * math.sin(_air.value * 2 * math.pi)),
              child: child,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.86),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: IslandPic(
                  s.stage,
                  height: h,
                  silhouette: s.shadow,
                  mist: const Color(0xFF120C36),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _speech(Voice voice, String text, {required bool right}) {
    // Big letters on a small phone need the room more than the face does.
    final tight =
        MediaQuery.sizeOf(context).width < 400 &&
        MediaQuery.textScalerOf(context).scale(10) > 14;
    final face = _Face(
      voice,
      size: tight ? 52 : 84,
      happy: widget.scene == Saga.scenes.last,
    );
    final words = Expanded(
      child: Container(
        key: ValueKey(_line),
        constraints: const BoxConstraints(minHeight: 92),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFBF2), Color(0xFFF1E4FF)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFB79CFF), width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Txt(
              Saga.nameOf(voice),
              style: baloo(
                15,
                weight: 800,
                color: const Color(0xFF7A4FD0),
                height: 1.2,
              ),
            ),
            Txt(
              text,
              key: const Key('saga-line'),
              style: baloo(
                18,
                weight: 700,
                color: const Color(0xFF35276E),
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: right
            ? [words, const SizedBox(width: 6), face]
            : [face, const SizedBox(width: 6), words],
      ),
    );
  }
}

/// Who speaks.
class _Face extends StatelessWidget {
  const _Face(this.voice, {required this.size, required this.happy});

  /// Nib, once everything is well.
  final bool happy;
  final Voice voice;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: FittedBox(
      child: voice == Voice.luma
          ? const LumaPortrait(size: 84)
          : IslandPic(switch (voice) {
              Voice.dewey => FolkBook.of(Folk.dewey).picture,
              Voice.pell => FolkBook.of(Folk.pell).picture,
              Voice.mossback => 'mossback',
              Voice.ondo => 'ondo',
              Voice.grain => 'grain',
              Voice.sandman => 'sandman_asleep',
              _ => happy ? 'nib_happy' : 'nib',
            }, height: 84),
    ),
  );
}

/// Moonlight behind the picture, and a few motes in it.
class _GlowPainter extends CustomPainter {
  _GlowPainter(this.air) : super(repaint: air);
  final Animation<double> air;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = math.min(size.width, size.height) * 0.62;
    if (r <= 0) return;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xA6A98BFF), Color(0x4D7F6BE0), Color(0x007F6BE0)],
          stops: [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    for (var i = 0; i < 14; i++) {
      final a = i * 2.4 + air.value * 2 * math.pi * (i.isEven ? 1 : -1);
      final d = r * (0.45 + 0.5 * ((i * 37) % 100) / 100);
      canvas.drawCircle(
        c + Offset(math.cos(a) * d, math.sin(a) * d * 0.8),
        1.6 + (i % 3) * 0.7,
        Paint()..color = const Color(0xB3FFEBB8),
      );
    }
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.air != air;
}
