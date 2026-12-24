import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../config/islands.dart';

/// The looks of the island packs (1.6 launch): the same pictures in
/// another colour, so they cost no download and fit every frame.
abstract final class PackLook {
  /// The pack that dresses the picture [name], if one does.
  static IslandId? of(String name) => switch (name) {
    'dream_boat' => IslandId.sleepsea,
    'ondo' => IslandId.stargarden,
    'dune_caravan' => IslandId.dunes,
    _ when name.startsWith('nautilus_bell_') => IslandId.sleepsea,
    _ => null,
  };

  static const Map<IslandId, ColorFilter> filters = {
    // Moonsilver: hardly any colour, a little brighter.
    IslandId.sleepsea: ColorFilter.matrix([
      0.369, 0.755, 0.076, 0, 0, //
      0.225, 0.899, 0.076, 0, 0, //
      0.225, 0.755, 0.220, 0, 0, //
      0, 0, 0, 1, 0,
    ]),
    // Sunrise: the hues turned by 120 degrees.
    IslandId.stargarden: ColorFilter.matrix([
      -0.374, 0.480, 0.989, 0, 0, //
      0.466, 0.503, -0.150, 0, 0, //
      -0.383, 1.793, -0.516, 0, 0, //
      0, 0, 0, 1, 0,
    ]),
    // Sunset: by 90 degrees.
    IslandId.dunes: ColorFilter.matrix([
      0, 0, 1, 0, 0, //
      0.356, 0.855, -0.211, 0, 0, //
      -0.574, 1.430, 0.144, 0, 0, //
      0, 0, 0, 1, 0,
    ]),
  };

  /// [picture] of [name], dressed if the player owns its look.
  static Widget wrap(String name, Widget picture) {
    final id = of(name);
    if (id == null) return picture;
    return Consumer(
      child: picture,
      builder: (_, ref, child) =>
          ref.watch(
                gameProvider.select((m) => m.game?.launch.packs.contains(id)),
              ) ??
              false
          ? ColorFiltered(colorFilter: filters[id]!, child: child)
          : child!,
    );
  }

  /// The look itself, for the Shop.
  static Widget preview(IslandId id, Widget picture) =>
      ColorFiltered(colorFilter: filters[id]!, child: picture);
}
