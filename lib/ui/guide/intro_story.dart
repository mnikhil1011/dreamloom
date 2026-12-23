import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../world/sprite_catalog.dart';
import '../world/sprite_manifest.dart';
import 'luma_bubble.dart';
import 'luma_lessons.dart';
import '../../ui/widgets/txt.dart';

/// The story frames' captions as written in the renderer's manifest
/// (used until the manifest is read, and if it cannot be).
const fallbackStoryCaptions = [
  'The looms of Dreamloom had gone quiet...',
  '...until a little lantern-moth woke up.',
  'One by one, the looms began to glow.',
  'And by dawn, the whole town was dreaming again.',
];

/// Reads the captions from `assets/3d/sprites/manifest.json`.
Future<List<String>> loadStoryCaptions([AssetBundle? bundle]) async {
  try {
    final json = await (bundle ?? rootBundle).loadString(spriteManifestAsset);
    final m = SpriteManifest.parse(json);
    return [
      for (var i = 0; i < storyFrames.length; i++)
        m[storyFrames[i]]?.caption ?? fallbackStoryCaptions[i],
    ];
  } catch (_) {
    return fallbackStoryCaptions;
  }
}

String storyAsset(int i) {
  final name = storyFrames[i];
  return '${spriteWebpRoot}story/$name.webp';
}

/// The opening story: four full-screen frames with slow Ken Burns motion,
/// the manifest's captions, and Luma typing her lines. Tap to move on;
/// Skip is always there. Shown once: [onDone] is called when it ends or
/// is skipped, and the integrator saves that it was seen.
class IntroStory extends StatefulWidget {
  const IntroStory({
    super.key,
    required this.onDone,
    this.captions,
    this.lines = introLines,
  });

  final VoidCallback onDone;

  /// Override the captions (tests); by default they come from the manifest.
  final List<String>? captions;
  final List<LumaLine> lines;

  @override
  State<IntroStory> createState() => IntroStoryState();
}

class IntroStoryState extends State<IntroStory>
    with SingleTickerProviderStateMixin {
  late final AnimationController _kb = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );
  final _typer = TypewriterController();
  late List<String> _captions = widget.captions ?? fallbackStoryCaptions;
  int _frame = 0;
  bool _typed = false;
  bool _finished = false;

  int get frame => _frame;
  List<String> get captions => _captions;

  @override
  void initState() {
    super.initState();
    if (widget.captions == null) {
      unawaited(
        loadStoryCaptions().then((c) {
          if (mounted) setState(() => _captions = c);
        }),
      );
    }
  }

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Runs again on every MediaQuery change (bars, keyboard, text size):
    // start the first frame's drift only once, or the picture jumps back.
    if (_started) return;
    _started = true;
    _startKenBurns();
    _precache(_frame + 1);
  }

  void _precache(int i) {
    if (i < storyFrames.length) {
      unawaited(
        precacheImage(AssetImage(storyAsset(i)), context, onError: (_, _) {}),
      );
    }
  }

  void _startKenBurns() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _kb.value = 0.5;
    } else {
      _kb.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _kb.dispose();
    // The four frames are about 5.8 MB each decoded; the story is shown
    // once, so give the memory back to the town.
    for (var i = 0; i < storyFrames.length; i++) {
      unawaited(AssetImage(storyAsset(i)).evict());
    }
    super.dispose();
  }

  bool get _last => _frame == storyFrames.length - 1;

  /// A tap: finish the line, else go to the next frame (or end).
  void advance() {
    if (_finished) return;
    if (_typer.isTyping) {
      _typer.finish();
      return;
    }
    if (_last) {
      _finish();
      return;
    }
    setState(() {
      _frame++;
      _typed = false;
    });
    _startKenBurns();
    _precache(_frame + 1);
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onDone();
  }

  /// Each frame drifts its own way.
  static const _drift = [
    (Alignment(-0.3, -0.2), Alignment(0.2, 0.1), 1.05, 1.16),
    (Alignment(0.3, 0.1), Alignment(-0.1, -0.15), 1.16, 1.06),
    (Alignment(-0.2, 0.2), Alignment(0.25, -0.1), 1.06, 1.15),
    (Alignment(0, 0.25), Alignment(0, -0.2), 1.14, 1.04),
  ];

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final line = widget.lines[_frame.clamp(0, widget.lines.length - 1)];
    final imageH = size.height * 0.68;
    return Semantics(
      label: tr('Story, part {0} of {1}', [_frame + 1, storyFrames.length]),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: advance,
        child: Material(
          color: const Color(0xFF0E0C2A),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: imageH,
                child: ClipRect(
                  child: AnimatedSwitcher(
                    duration: Duration(milliseconds: reduce ? 150 : 700),
                    child: AnimatedBuilder(
                      key: ValueKey(_frame),
                      animation: _kb,
                      builder: (context, child) {
                        final (a, b, s0, s1) = _drift[_frame % _drift.length];
                        final t = Curves.easeInOut.transform(_kb.value);
                        return Transform.scale(
                          scale: s0 + (s1 - s0) * t,
                          alignment: Alignment.lerp(a, b, t)!,
                          child: child,
                        );
                      },
                      child: Image.asset(
                        storyAsset(_frame),
                        key: Key('story-frame-$_frame'),
                        fit: BoxFit.cover,
                        width: size.width,
                        height: imageH,
                        filterQuality: FilterQuality.medium,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: Color(0xFF1B1846)),
                      ),
                    ),
                  ),
                ),
              ),
              // Fade the picture into the night below it.
              Positioned(
                left: 0,
                right: 0,
                top: imageH * 0.62,
                height: imageH * 0.38 + 2,
                child: const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x000E0C2A), Color(0xFF0E0C2A)],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                top: imageH - 74,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  child: Txt(
                    _captions[_frame],
                    key: ValueKey('caption-$_frame'),
                    textAlign: TextAlign.center,
                    style:
                        baloo(
                          23,
                          weight: 700,
                          color: Palette.text,
                          height: 1.2,
                        ).copyWith(
                          shadows: const [
                            Shadow(color: Color(0xCC000010), blurRadius: 10),
                          ],
                        ),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                top: imageH + 6,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LumaPortrait(mood: line.mood, size: 76),
                    const SizedBox(width: 10),
                    Flexible(
                      child: SpeechBubble(
                        tailUp: true,
                        child: Typewriter(
                          line.text,
                          key: ValueKey('intro-line-$_frame'),
                          controller: _typer,
                          style: baloo(
                            16,
                            weight: 600,
                            color: bubbleInk,
                            height: 1.25,
                          ),
                          onDone: () {
                            if (mounted) setState(() => _typed = true);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: pad.bottom + 28,
                child: Column(
                  children: [
                    if (_last && _typed)
                      FilledButton(
                        key: const Key('intro-done'),
                        onPressed: _finish,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(220, 52),
                        ),
                        child: Txt(
                          "Let's weave!",
                          style: baloo(18, weight: 800, color: Palette.skyTop),
                        ),
                      )
                    else
                      AnimatedOpacity(
                        opacity: _typed ? 1 : 0,
                        duration: const Duration(milliseconds: 300),
                        child: Txt(
                          'Tap to continue',
                          style: baloo(14, weight: 600, color: Palette.textDim),
                        ),
                      ),
                    const SizedBox(height: 16),
                    _Dots(count: storyFrames.length, active: _frame),
                  ],
                ),
              ),
              Positioned(
                top: pad.top + 10,
                right: 12,
                child: Semantics(
                  button: true,
                  label: tr('Skip story'),
                  excludeSemantics: true,
                  onTap: _finish,
                  child: TextButton(
                    key: const Key('intro-skip'),
                    onPressed: _finish,
                    style: TextButton.styleFrom(
                      foregroundColor: Palette.text,
                      backgroundColor: const Color(0x66000020),
                      minimumSize: const Size(64, 44),
                      shape: const StadiumBorder(),
                    ),
                    child: Txt('Skip', style: baloo(14, weight: 700)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.active});
  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == active ? 22 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == active ? Palette.moonGold : Palette.textDim,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
