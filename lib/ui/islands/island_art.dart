import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../config/islands.dart';
import '../world/clock_hands.dart';
import '../world/sprite_manifest.dart';
import 'pack_look.dart';

/// A picture from the islands' sprite set, outside the drawn map (the
/// world map, journeys, cards). Decoded no bigger than it is shown.
class IslandPic extends StatelessWidget {
  const IslandPic(
    this.name, {
    super.key,
    required this.height,
    this.silhouette = false,
    this.mist,
  });

  final String name;
  final double height;

  /// A misty shape only: an island nobody has reached yet.
  final bool silhouette;

  /// The shape's colour, where the usual dark one would not show.
  final Color? mist;

  /// A name with a folder ("village/village_cottage_a") is a picture of
  /// that group; a bare one is of the islands' set. A colour after it
  /// ("showpieces/loom_workshop_t2#ffb7dc") is the roof's, see [roofed].
  static String asset(String name) {
    final n = name.split('#').first;
    return n.contains('/')
        ? '$spriteWebpRoot$n.webp'
        : '${spriteWebpRoot}islands/$n.webp';
  }

  /// [name] with its roof in [color], as the town's map shows it.
  static String roofed(String name, int color) =>
      '$name#${(color & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  static int decodedHeight(double height, double dpr) =>
      (height * dpr).ceil().clamp(1, 1100);

  /// The picture as it is kept in the cache: the same for [KeepPics].
  static ImageProvider provider(String name, int decoded) =>
      switch (name.split('#')) {
        [final n, final hex] => RoofPic(
          n,
          Color(0xFF000000 | int.parse(hex, radix: 16)),
          decoded,
        ),
        _ => ResizeImage(AssetImage(asset(name)), height: decoded),
      };

  /// The town's sprite sheet facts, once it is loaded.
  static SpriteManifest? shapes;

  /// How much of a town picture is the building or person itself, with as
  /// much sky on both sides: the moon shadow makes it wider on the right,
  /// which pushed them to the left of their card (1.8). Null: all of it.
  static (SpriteInfo, double)? townPic(String name) {
    if (!name.contains('/')) return null;
    final i = shapes?[name.split('#').first.split('/').last];
    if (i == null || i.anchor.dx <= 0) return null;
    final share = 2 * i.anchor.dx * 1.1 / i.width;
    return share >= 1 ? null : (i, share);
  }

  /// The decoded sizes of each picture shown so far.
  static final Map<String, Set<int>> _sizes = {};

  /// Drops [name] from the picture cache, in every size it was shown.
  static void evict(String name) {
    for (final h in _sizes.remove(name) ?? const <int>{}) {
      unawaited(provider(name, h).evict());
    }
  }

  /// The world-map model of [id], or the dream town for null.
  static String mapName(IslandId? id) => switch (id) {
    null => 'map_town',
    IslandId.sleepsea => 'map_sleepsea',
    IslandId.stargarden => 'map_stargarden',
    IslandId.dunes => 'map_dunes',
  };

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decoded = decodedHeight(height, dpr);
    (_sizes[name] ??= {}).add(decoded);
    final body = townPic(name);
    final short = name.split('#').first.split('/').last;
    final picture = Image(
      image: provider(name, decoded),
      height: height,
      width: body == null ? null : height * body.$1.width / body.$1.height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      color: silhouette ? mist ?? const Color(0xFF3A3570) : null,
      colorBlendMode: silhouette ? BlendMode.srcIn : null,
      // A picture that can't be read leaves its room empty.
      errorBuilder: (_, _, _) => SizedBox(height: height),
    );
    final image = silhouette || !ClockHands.heights.containsKey(short)
        ? picture
        : ValueListenableBuilder<int>(
            valueListenable: ClockHands.now,
            builder: (_, minutes, child) => CustomPaint(
              foregroundPainter: ClockHands(short, minutes),
              child: child,
            ),
            child: picture,
          );
    final shown = body == null
        ? image
        : FittedBox(
            fit: BoxFit.scaleDown,
            // The shadow fades out where the picture is cut.
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: const LinearGradient(
                stops: [0.96, 1],
                colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
              ).createShader,
              child: ClipRect(
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: body.$2,
                  child: image,
                ),
              ),
            ),
          );
    return silhouette ? shown : PackLook.wrap(name, shown);
  }
}

/// A building with its roof in a colour of its own, mixed as the town's map
/// does it: the roof's shape in that colour, multiplied over the grey one.
@immutable
class RoofPic extends ImageProvider<RoofPic> {
  const RoofPic(this.name, this.color, this.height);

  final String name;
  final Color color;
  final int height;

  @override
  Future<RoofPic> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(RoofPic key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(_load());

  Future<ui.Image> _decoded(String asset) async {
    final codec = await ui.instantiateImageCodecFromBuffer(
      await rootBundle.loadBuffer(asset),
      targetHeight: height,
    );
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    return image;
  }

  Future<ImageInfo> _load() async {
    // Both at once. No roof of its own: the picture as it is.
    final (whole, roof) = await (
      _decoded(IslandPic.asset(name)),
      _decoded(IslandPic.asset('${name}_roof'))
          .then<ui.Image?>((i) => i, onError: (_) => null),
    ).wait;
    if (roof == null) return ImageInfo(image: whole);
    final all = Rect.fromLTWH(
      0,
      0,
      whole.width.toDouble(),
      whole.height.toDouble(),
    );
    final rec = ui.PictureRecorder();
    Canvas(rec)
      ..drawImage(whole, Offset.zero, Paint())
      ..saveLayer(all, Paint()..blendMode = BlendMode.multiply)
      ..drawImageRect(
        roof,
        Rect.fromLTWH(0, 0, roof.width.toDouble(), roof.height.toDouble()),
        all,
        Paint(),
      )
      ..drawRect(
        all,
        Paint()
          ..color = color
          ..blendMode = BlendMode.srcIn,
      )
      ..restore();
    final pic = rec.endRecording();
    final made = await pic.toImage(whole.width, whole.height);
    pic.dispose();
    whole.dispose();
    roof.dispose();
    return ImageInfo(image: made);
  }

  @override
  bool operator ==(Object other) =>
      other is RoofPic &&
      other.name == name &&
      other.color == color &&
      other.height == height;

  @override
  int get hashCode => Object.hash(name, color, height);
}

/// Loads pictures before a page needs them and keeps them while it stands,
/// so the page opens with its tiles full on a slow phone too (QA 1.6.4).
/// One after the other: the screen around it goes first.
class KeepPics extends StatefulWidget {
  const KeepPics(this.pics, {super.key, this.child = const SizedBox.shrink()});

  /// Each picture and the height it will be shown at.
  final List<(String, double)> pics;
  final Widget child;

  @override
  State<KeepPics> createState() => _KeepPicsState();
}

class _KeepPicsState extends State<KeepPics> {
  final List<(ImageStream, ImageStreamListener)> _kept = [];
  double? _dpr;

  /// Bumped when the pictures are asked for anew; an older round stops.
  int _round = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dpr = MediaQuery.devicePixelRatioOf(context);
    if (dpr == _dpr) return;
    _dpr = dpr;
    _start();
  }

  @override
  void didUpdateWidget(KeepPics old) {
    super.didUpdateWidget(old);
    if (!listEquals(old.pics, widget.pics)) _start();
  }

  void _start() {
    final round = ++_round;
    _release();
    WidgetsBinding.instance.addPostFrameCallback((_) => _next(round, 0));
  }

  void _next(int round, int i) {
    if (!mounted || round != _round || i >= widget.pics.length) return;
    final (name, height) = widget.pics[i];
    var went = false;
    void on() {
      if (went) return;
      went = true;
      _next(round, i + 1);
    }

    final stream = IslandPic.provider(
      name,
      IslandPic.decodedHeight(height, _dpr!),
    ).resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener((info, _) {
      info.dispose();
      on();
    }, onError: (_, _) => on());
    _kept.add((stream, listener));
    stream.addListener(listener);
  }

  void _release() {
    for (final (stream, listener) in _kept) {
      stream.removeListener(listener);
    }
    _kept.clear();
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
