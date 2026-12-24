import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../config/islands.dart';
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
  /// that group; a bare one is of the islands' set.
  static String asset(String name) => name.contains('/')
      ? '$spriteWebpRoot$name.webp'
      : '${spriteWebpRoot}islands/$name.webp';

  /// The decoded sizes of each picture shown so far.
  static final Map<String, Set<int>> _sizes = {};

  /// Drops [name] from the picture cache, in every size it was shown.
  static void evict(String name) {
    for (final h in _sizes.remove(name) ?? const <int>{}) {
      unawaited(ResizeImage(AssetImage(asset(name)), height: h).evict());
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
    final decoded = (height * dpr).ceil().clamp(1, 1100);
    (_sizes[name] ??= {}).add(decoded);
    final image = Image.asset(
      asset(name),
      height: height,
      cacheHeight: decoded,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      color: silhouette ? mist ?? const Color(0xFF3A3570) : null,
      colorBlendMode: silhouette ? BlendMode.srcIn : null,
      // A picture that can't be read leaves its room empty.
      errorBuilder: (_, _, _) => SizedBox(height: height),
    );
    return silhouette ? image : PackLook.wrap(name, image);
  }
}
