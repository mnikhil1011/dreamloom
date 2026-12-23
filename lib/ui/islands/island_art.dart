import 'package:material_ui/material_ui.dart';

import '../../config/islands.dart';
import '../world/sprite_manifest.dart';

/// A picture from the islands' sprite set, outside the drawn map (the
/// world map, journeys, cards). Decoded no bigger than it is shown.
class IslandPic extends StatelessWidget {
  const IslandPic(
    this.name, {
    super.key,
    required this.height,
    this.silhouette = false,
  });

  final String name;
  final double height;

  /// A misty shape only: an island nobody has reached yet.
  final bool silhouette;

  static String asset(String name) => '${spriteWebpRoot}islands/$name.webp';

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
    return Image.asset(
      asset(name),
      height: height,
      cacheHeight: (height * dpr).ceil().clamp(1, 1100),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      color: silhouette ? const Color(0xFF3A3570) : null,
      colorBlendMode: silhouette ? BlendMode.srcIn : null,
      // A picture that can't be read leaves its room empty.
      errorBuilder: (_, _, _) => SizedBox(height: height),
    );
  }
}
