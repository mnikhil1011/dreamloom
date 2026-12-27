import 'dart:convert';
import 'dart:ui';

/// Where the renderer's manifest and the shipped WebP sprites live.
const String spriteManifestAsset = 'assets/3d/sprites/manifest.json';
const String spriteWebpRoot = 'assets/3d/webp/';

/// The pixels-per-unit every world sprite was rendered at (the renderer's
/// fixed camera). Grounds are 160 ppu, so they draw ×1.5 bigger per pixel.
const double renderPpu = 240;

/// One entry of `assets/3d/sprites/manifest.json`: the colour image and
/// its optional additive glow layer and roof mask.
class SpriteInfo {
  const SpriteInfo({
    required this.name,
    required this.file,
    required this.width,
    required this.height,
    required this.anchor,
    required this.ppu,
    this.glow = false,
    this.roof = false,
    this.group = '',
    this.caption,
    this.pivot,
  });

  factory SpriteInfo.fromJson(String name, Map<String, Object?> j) {
    final a = (j['anchor']! as List).cast<num>();
    return SpriteInfo(
      name: name,
      file: j['file']! as String,
      width: (j['w']! as num).toInt(),
      height: (j['h']! as num).toInt(),
      anchor: Offset(a[0].toDouble(), a[1].toDouble()),
      ppu: (j['ppu'] as num?)?.toDouble() ?? renderPpu,
      glow: j['glow'] == true,
      roof: j['roof'] == true,
      group: (j['group'] as String?) ?? '',
      caption: j['caption'] as String?,
      pivot: switch (j['pivot']) {
        final List<Object?> p when p.length == 2 => Offset(
          (p[0]! as num).toDouble(),
          (p[1]! as num).toDouble(),
        ),
        _ => null,
      },
    );
  }

  final String name;

  /// The master PNG path relative to `assets/3d/sprites/`, e.g.
  /// `luma/luma_idle_0.png`. The app ships the WebP twin.
  final String file;
  final int width;
  final int height;

  /// The pixel (in the full-size image) where the model's ground origin
  /// sits. Drawn at the projected world point.
  final Offset anchor;
  final double ppu;
  final bool glow;
  final bool roof;
  final String group;

  /// Story frames carry their caption here (not baked into the picture).
  final String? caption;

  /// Turning layers (a well crank, a loom wheel): the pixel they rotate
  /// about. Their [anchor] is the building's ground point.
  final Offset? pivot;

  String get _stem => file.substring(0, file.length - 4);

  /// The folder inside `assets/3d/webp/`, e.g. `luma`.
  String get folder => file.split('/').first;

  String get colorAsset => '$spriteWebpRoot$_stem.webp';
  String get glowAsset => '$spriteWebpRoot${_stem}_glow.webp';
  String get roofAsset => '$spriteWebpRoot${_stem}_roof.webp';

  /// The load unit: an animation family or a building's tiers. Packs are
  /// what the [SpriteBank] decodes, atlases and evicts together.
  ///
  /// Big sprites (buildings, portraits, story frames) are packs of their
  /// own: only the tiers in use are decoded, and batching gains nothing
  /// for one big blit anyway.
  ///
  /// Family packs are marked `family:` so a family of small sprites never
  /// shares an id with a big sprite of the same name (`moon_well_t1` and
  /// `moon_well`).
  ///
  /// Pictures for menus stay out of the town's atlas: each is alone too.
  String get pack {
    if (group == 'menu' || width * height > bigSpritePixels) {
      return '$folder/$name';
    }
    return _folderPacks.contains(folder)
        ? folder
        : '$folder/family:${spriteFamily(name)}';
  }

  /// Above this many pixels a sprite gets its own pack.
  static const int bigSpritePixels = 200000;

  /// Characters that walk get mirrored frames baked into their atlas, so
  /// a crowd going either way still draws in one batch.
  bool get isWalker =>
      group == 'villager' || group == 'keeper' || group == 'helper';
}

/// Folders of small props that are always used together, so they share
/// one pack (and so one atlas, which keeps them in one draw batch).
const _folderPacks = {'props', 'boulevard', 'market', 'moments', 'fx', 'folk'};

final _frameSuffix = RegExp(r'(_(walk|idle|talk|point|happy))?(_\d+)?$');
final _tierSuffix = RegExp(r'_t\d+$');

/// `villager_blue_walk_3` -> `villager_blue`, `loom_workshop_2` ->
/// `loom_workshop`, `luma_talk` -> `luma`.
String spriteFamily(String name) {
  var f = name.replaceFirst(_frameSuffix, '');
  f = f.replaceFirst(_tierSuffix, '');
  return f.isEmpty ? name : f;
}

class SpriteManifest {
  SpriteManifest(this.sprites);

  factory SpriteManifest.parse(String source) {
    final raw = jsonDecode(source) as Map<String, Object?>;
    return SpriteManifest({
      for (final e in raw.entries)
        e.key: SpriteInfo.fromJson(e.key, e.value! as Map<String, Object?>),
    });
  }

  final Map<String, SpriteInfo> sprites;

  SpriteInfo? operator [](String name) => sprites[name];
  bool contains(String name) => sprites.containsKey(name);
  int get length => sprites.length;

  /// Every sprite in [pack].
  List<SpriteInfo> packMembers(String pack) => [
    for (final s in sprites.values)
      if (s.pack == pack) s,
  ];

  Set<String> get packs => {for (final s in sprites.values) s.pack};

  /// Uncompressed RGBA bytes of the given sprites at [scale] (all layers).
  int decodedBytes(Iterable<String> names, {double scale = 1}) {
    var total = 0;
    for (final n in names) {
      final s = sprites[n];
      if (s == null) continue;
      final px = (s.width * scale).ceil() * (s.height * scale).ceil();
      total += px * 4 * (1 + (s.glow ? 1 : 0) + (s.roof ? 1 : 0));
    }
    return total;
  }
}
