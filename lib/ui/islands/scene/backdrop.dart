import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../config/islands.dart';
import '../../widgets/txt.dart';
import 'scene_data.g.dart';
import 'scenery.dart';

/// One painted plate of assets/scenery, stretched over its box.
class Plate extends StatelessWidget {
  const Plate(this.name, {super.key, this.width = 1000});
  final String name;
  final int width;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/scenery/$name.webp',
    fit: BoxFit.fill,
    cacheWidth: width,
    filterQuality: FilterQuality.medium,
    gaplessPlayback: true,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}

/// The world map from close by, for the ride over the water: [at] (0..1 of
/// the picture) is in the middle of the screen.
class WorldBackdrop extends StatelessWidget {
  const WorldBackdrop({
    super.key,
    required this.at,
    this.zoom = 1.7,
    this.station = true,
  });

  final Offset at;
  final double zoom;

  /// Off when the station itself is drawn big in front.
  final bool station;

  static Offset spot(String name) {
    final s = scenerySpots['world']![name]!.first;
    return Offset(s.$1, s.$2);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final screen = Size(box.maxWidth, box.maxHeight);
      if (screen.isEmpty) return const SizedBox.shrink();
      final fit = SceneView('world', screen, aspect: 0.6);
      final v = SceneView('world', fit.size * zoom, aspect: 0.6);
      final left = (screen.width / 2 - at.dx * v.size.width).clamp(
        screen.width - v.size.width,
        0.0,
      );
      final top = (screen.height / 2 - at.dy * v.size.height).clamp(
        screen.height - v.size.height,
        0.0,
      );
      Widget stand(String spot, String pic, double width) {
        final foot = v.at(v.spots(spot).first);
        final p = islandPics[pic]!;
        return StandPic(
          pic,
          foot: foot,
          shadow: false,
          scale: v.size.width * width / p.$1,
        );
      }

      return ClipRect(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: left,
              top: top,
              width: v.size.width,
              height: v.size.height,
              child: RepaintBoundary(
                child: Stack(
                  clipBehavior: Clip.none,
                  fit: StackFit.expand,
                  children: [
                    const Plate('world_back'),
                    const Plate('world_land'),
                    stand('town', 'map_town', 0.33),
                    if (station) stand('station', 'drift_station', 0.21),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// A place's own scenery for the end of a ride. [come] 0 to 1 brings its
/// land into the picture; [look] is what part of the sky is in sight.
class PlaceBackdrop extends StatelessWidget {
  const PlaceBackdrop({
    super.key,
    required this.name,
    required this.come,
    this.look = 0,
  });

  final String name;
  final double come;

  /// 0: as the place shows it; 1: from far below or above.
  final double look;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final screen = Size(box.maxWidth, box.maxHeight);
      if (screen.isEmpty) return const SizedBox.shrink();
      final v = SceneView(name, screen, aspect: 0.6);
      final left = (screen.width - v.size.width) / 2;
      final top = (screen.height - v.size.height) / 2;
      return ClipRect(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: left,
              top: top,
              width: v.size.width,
              height: v.size.height,
              child: Transform.scale(
                scale: 1 + 0.7 * look.abs(),
                alignment: Alignment(0, look),
                child: Plate('${name}_back'),
              ),
            ),
            if (come > 0)
              Positioned(
                left: left,
                top: top + (1 - come) * screen.height * 0.8,
                width: v.size.width,
                height: v.size.height,
                child: Opacity(
                  opacity: math.min(1, come * 2),
                  child: Plate('${name}_land'),
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// Dunes rolling by under the evening sky; every strip goes at its own
/// pace, its picture turned round each time so that no seam shows.
class DunesBackdrop extends StatelessWidget {
  const DunesBackdrop({super.key, required this.way});
  final double way;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = box.maxWidth;
      final h = box.maxHeight;
      if (w <= 0 || h <= 0) return const SizedBox.shrink();
      final skyW = math.max(w * 1.15, h * 0.62 / 0.75);
      Widget strip(String name, double top, double pace) {
        final wide = math.max(w * 1.5, h * 0.7);
        final gone = way * pace * wide;
        final first = (gone / wide).floor();
        return Positioned(
          left: 0,
          top: h * top,
          width: w,
          height: wide / 1.2,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = first; i < first + 2 || i * wide - gone < w; i++)
                Positioned(
                  left: i * wide - gone,
                  top: 0,
                  width: wide + 1,
                  height: wide / 1.2,
                  child: Transform.flip(
                    flipX: i.isOdd,
                    child: Plate('dunes_$name'),
                  ),
                ),
            ],
          ),
        );
      }

      return ClipRect(
        child: ColoredBox(
          color: const Color(0xFFD9785E),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: (w - skyW) / 2 - way * w * 0.06,
                top: 0,
                width: skyW,
                height: skyW * 0.75,
                child: const Plate('dunes_sky'),
              ),
              strip('2', 0.40, 1.4),
              strip('1', 0.52, 2.6),
              strip('0', 0.66, 4.4),
            ],
          ),
        ),
      );
    },
  );
}

/// "Chapter 2 · The sleeping sea": an island's name as it comes into sight.
class ArrivalCard extends StatelessWidget {
  const ArrivalCard(this.id, {super.key, this.nameKey});
  final IslandId id;
  final Key? nameKey;

  static const Map<IslandId, (String, String)> chapters = {
    IslandId.sleepsea: ('Chapter 2', 'The sleeping sea'),
    IslandId.stargarden: ('Chapter 3', 'The garden above'),
    IslandId.dunes: ('Chapter 4', 'The hour that stopped'),
  };

  @override
  Widget build(BuildContext context) {
    const glow = [
      Shadow(color: Color(0xE6100D30), blurRadius: 6),
      Shadow(color: Color(0xE6100D30), blurRadius: 16),
    ];
    final (chapter, line) = chapters[id]!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Txt(
          chapter,
          style: baloo(
            16,
            weight: 700,
            color: Palette.moonGold,
          ).copyWith(shadows: glow),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Txt(
            Islands.of(id).name,
            key: nameKey,
            style: baloo(
              34,
              weight: 800,
              height: 1.1,
              color: Palette.windowGlow,
            ).copyWith(shadows: glow),
          ),
        ),
        Txt(
          line,
          textAlign: TextAlign.center,
          style: baloo(17, weight: 600).copyWith(shadows: glow),
        ),
      ],
    );
  }
}
