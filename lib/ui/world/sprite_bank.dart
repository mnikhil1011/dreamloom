import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'sprite_atlas.dart';
import 'sprite_catalog.dart';
import 'sprite_manifest.dart';

/// Reads an asset's bytes. The app uses the root bundle; tests read files.
typedef AssetBytesLoader = Future<Uint8List> Function(String asset);

Future<Uint8List> rootBundleLoader(String asset) async =>
    (await rootBundle.load(asset)).buffer.asUint8List();

/// A sprite ready to draw: its colour, mirrored colour (walkers), glow
/// layers and hit mask, all inside one atlas page per layer.
class SpriteFrame {
  SpriteFrame({
    required this.info,
    required this.color,
    this.flipped,
    this.glow,
    this.softGlow,
    required this.hitMask,
  });

  final SpriteInfo info;
  final AtlasRegion color;
  final AtlasRegion? flipped;
  final AtlasRegion? glow;
  final AtlasRegion? softGlow;
  final HitMask hitMask;

  String get name => info.name;
  ui.Offset get anchor => info.anchor;

  /// The sprite's rectangle on screen when its anchor is drawn at [at]
  /// with [scale] screen pixels per full-size sprite pixel.
  ui.Rect screenRect(ui.Offset at, double scale) => ui.Rect.fromLTWH(
    at.dx - anchor.dx * scale,
    at.dy - anchor.dy * scale,
    info.width * scale,
    info.height * scale,
  );

  /// Whether [p] hits a visible part of the sprite drawn at [at].
  bool hit(ui.Offset p, ui.Offset at, double scale, {bool flip = false}) {
    final r = screenRect(at, scale);
    if (!r.inflate(6).contains(p)) return false;
    var u = (p.dx - r.left) / r.width;
    final v = (p.dy - r.top) / r.height;
    if (flip) u = 1 - u;
    return hitMask.hit(u.clamp(0, 0.9999), v.clamp(0, 0.9999));
  }
}

class _Pack {
  _Pack(this.id);
  final String id;
  final pages = <ui.Image>[];
  final frames = <String, SpriteFrame>{};
  int bytes = 0;
  int lastUsed = 0;

  void dispose() {
    for (final p in pages) {
      p.dispose();
    }
    pages.clear();
    frames.clear();
  }
}

class _Tint {
  _Tint(this.image, this.lastUsed);
  final ui.Image image;
  int lastUsed;
  int get bytes => image.width * image.height * 4;
}

/// How sharp the sprites are decoded, and how much memory they may use.
/// Pick from the device's RAM (the integrator reads it once at start-up,
/// e.g. through `ActivityManager.isLowRamDevice` / total memory).
enum SpriteQuality {
  /// 2 GB phones (Android 7 Go-class): the art's size at zoom 1.
  low(0.625, 48 << 20),

  /// Most phones: sharp up to zoom 1.3.
  normal(0.8, 96 << 20),

  /// 4 GB and up, tablets: full 240 ppu, sharp at zoom 1.6.
  high(1.0, 144 << 20);

  const SpriteQuality(this.decodeScale, this.budgetBytes);
  final double decodeScale;
  final int budgetBytes;
}

/// Loads, packs, caches and evicts the world sprites.
///
/// **Why runtime atlases.** Sprites ship as the renderer's individual WebP
/// files (5.7 MB; build-time atlases would need a second encode step and
/// either one fixed resolution or several copies in the APK). At load time
/// the bank decodes one *pack* (an animation family, a building's tiers,
/// or a folder of small props) at the device's decode scale, then draws it
/// into one or more ≤2048² atlas pages. Packing at runtime lets it:
/// - pick the resolution per device (0.625 on low-memory phones, which is
///   the art's on-screen size at zoom 1, and cuts memory by 60%; see
///   [SpriteQuality]);
/// - bake mirrored frames for walkers, so crowds going both ways draw in
///   one `drawAtlas` batch (RSTransform cannot mirror);
/// - bake the soft bloom once at half resolution with a real blur, so the
///   frame never runs a blur filter.
///
/// **Memory.** Everything decoded is counted. Least-recently-drawn packs
/// are freed once [budgetBytes] is passed; packs drawn in the last
/// [keepFrames] frames are never freed, so a scene that needs more than
/// the budget degrades to "over budget" rather than reloading every frame.
class SpriteBank extends ChangeNotifier {
  SpriteBank({
    required this.manifest,
    AssetBytesLoader? loader,
    this.decodeScale = 1,
    this.budgetBytes = 96 << 20,
    this.softGlowScale = 0.5,
    this.softGlowSigma = 12,
    this.keepFrames = 90,
    this.loadsAtOnce = 4,
  }) : _loader = loader ?? rootBundleLoader;

  /// Loads the manifest from the bundle, with decode scale and budget
  /// for the device's [quality].
  static Future<SpriteBank> load({
    AssetBytesLoader? loader,
    SpriteQuality quality = SpriteQuality.normal,
  }) async {
    final l = loader ?? rootBundleLoader;
    final json = utf8.decode(await l(spriteManifestAsset));
    return SpriteBank(
      manifest: SpriteManifest.parse(json),
      loader: l,
      decodeScale: quality.decodeScale,
      budgetBytes: quality.budgetBytes,
      loadsAtOnce: quality == SpriteQuality.low ? 2 : 4,
    );
  }

  final SpriteManifest manifest;
  final AssetBytesLoader _loader;

  /// Decoded pixels per full-size sprite pixel.
  final double decodeScale;
  final int budgetBytes;
  final double softGlowScale;

  /// Bloom blur radius, in full-size sprite pixels.
  final double softGlowSigma;
  final int keepFrames;

  /// How many packs are decoded and packed at the same time. All at once
  /// (40 and more when the town opens) asked cheap phones for hundreds of
  /// megabytes and a crowd of picture uploads in the same moment.
  final int loadsAtOnce;

  final _packs = <String, _Pack>{};
  final _loading = <String, Future<void>>{};
  // Every pack that came in or failed, evicted since or not.
  final _tried = <String>{};
  final _waiting = Queue<Completer<void>>();
  int _busy = 0;
  final _tints = <String, _Tint>{};
  final _tintLoading = <String>{};
  int _frame = 0;
  bool _disposed = false;

  /// Bytes held by atlases and tinted copies.
  int get bytesInUse =>
      _packs.values.fold(0, (a, p) => a + p.bytes) +
      _tints.values.fold(0, (a, t) => a + t.bytes);

  Iterable<String> get loadedPacks => _packs.keys;

  /// Call once per painted frame; the LRU counts in frames.
  void beginFrame() => _frame++;
  int get frameCount => _frame;

  bool isLoaded(String name) {
    final info = manifest[name];
    return info != null && _packs.containsKey(info.pack);
  }

  /// The frame for [name], or null while its pack is not loaded.
  SpriteFrame? frame(String name) {
    final info = manifest[name];
    if (info == null) return null;
    final p = _packs[info.pack];
    if (p == null) return null;
    p.lastUsed = _frame;
    return p.frames[name];
  }

  /// [frames] played at [fps], looping, at time [t] seconds.
  SpriteFrame? animFrame(List<String> frames, double t, {double fps = 10}) {
    if (frames.isEmpty) return null;
    final i = (t * fps).floor() % frames.length;
    return frame(frames[i < 0 ? i + frames.length : i]);
  }

  /// Loads every pack [names] belong to. Safe to call every frame: loaded
  /// and loading packs are skipped.
  Future<void> ensure(Iterable<String> names) {
    final todo = [
      for (final p in packsFor(manifest, names))
        if (!_packs.containsKey(p)) _loading[p] ??= _loadPack(p),
    ];
    return Future.wait(todo);
  }

  /// How much of what [names] need is here, 0 to 1. A picture that could
  /// not be loaded counts as done: it will not come.
  double share(Iterable<String> names) {
    final packs = packsFor(manifest, names);
    if (packs.isEmpty) return 1;
    var done = 0;
    for (final p in packs) {
      if (_tried.contains(p)) done++;
    }
    return done / packs.length;
  }

  /// Loads a district's sprites plus the common set.
  Future<void> ensureDistrict(WorldDistrict d) =>
      ensure([...commonSprites, ...?districtSprites[d]]);

  /// Frees a pack now (for example a district the player left).
  void evictPack(String pack) {
    _packs.remove(pack)?.dispose();
  }

  Future<void> _loadPack(String id) async {
    if (_busy >= loadsAtOnce) {
      final turn = Completer<void>();
      _waiting.add(turn);
      await turn.future;
    } else {
      _busy++;
    }
    try {
      if (_disposed) return;
      final members = [
        for (final s in manifest.packMembers(id))
          if (!supersededSprites.contains(s.name)) s,
      ];
      final pack = await _buildPack(id, members);
      if (_disposed) {
        pack.dispose();
        return;
      }
      pack.lastUsed = _frame;
      _packs[id] = pack;
      _tried.add(id);
      _evictOverBudget();
      notifyListeners();
    } catch (e) {
      // A missing or corrupt asset, or a decode that failed for lack of
      // memory: leave the pack unloaded (drawn as nothing) instead of
      // throwing out of ensure(), which callers don't await. Not sent to
      // Crashlytics, where uncaught errors count as fatal crashes.
      debugPrint('Sprite pack "$id" failed to load: $e');
      if (!_disposed) {
        _tried.add(id);
        notifyListeners();
      }
    } finally {
      _loading.remove(id);
      // The next in line takes this one's place.
      if (_waiting.isEmpty) {
        _busy--;
      } else {
        _waiting.removeFirst().complete();
      }
    }
  }

  Future<ui.Image> _decode(String asset, double scale, SpriteInfo s) async {
    final bytes = await _loader(asset);
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: math.max(1, (s.width * scale).round()),
      targetHeight: math.max(1, (s.height * scale).round()),
    );
    final f = await codec.getNextFrame();
    codec.dispose();
    return f.image;
  }

  Future<_Pack> _buildPack(String id, List<SpriteInfo> members) async {
    final ds = decodeScale;
    final colors = <ui.Image>[];
    final glows = <ui.Image?>[];
    final masks = <HitMask>[];
    try {
      for (final s in members) {
        final c = await _decode(s.colorAsset, ds, s);
        colors.add(c);
        glows.add(s.glow ? await _decode(s.glowAsset, ds, s) : null);
        final data = await c.toByteData();
        masks.add(
          data == null
              ? HitMask.solid()
              : HitMask.fromRgba(data.buffer.asUint8List(), c.width, c.height),
        );
      }
    } catch (_) {
      // Free what was decoded before the failure.
      for (final c in colors) {
        c.dispose();
      }
      for (final g in glows) {
        g?.dispose();
      }
      rethrow;
    }
    // Layout: colour, mirrored colour, sharp glow, soft glow.
    final pad = softGlowSigma * 2.5;
    final sizes = <ui.Size>[];
    final kinds = <(int, int)>[]; // (member, layer)
    for (var i = 0; i < members.length; i++) {
      final c = colors[i];
      final sz = ui.Size(c.width.toDouble(), c.height.toDouble());
      sizes.add(sz);
      kinds.add((i, 0));
      if (members[i].isWalker) {
        sizes.add(sz);
        kinds.add((i, 1));
      }
      if (glows[i] != null) {
        sizes.add(sz);
        kinds.add((i, 2));
        final s = members[i];
        final k = ds * softGlowScale;
        sizes.add(
          ui.Size(
            ((s.width + 2 * pad) * k).ceilToDouble(),
            ((s.height + 2 * pad) * k).ceilToDouble(),
          ),
        );
        kinds.add((i, 3));
      }
    }
    final (placed, pageSizes) = ShelfPacker().pack(sizes);
    final recorders = [for (final _ in pageSizes) ui.PictureRecorder()];
    final canvases = [for (final r in recorders) ui.Canvas(r)];
    final paint = ui.Paint()..filterQuality = ui.FilterQuality.medium;
    for (var j = 0; j < placed.length; j++) {
      final (i, layer) = kinds[j];
      final r = placed[j].rect;
      final canvas = canvases[placed[j].page];
      switch (layer) {
        case 0:
          if (members[i].group == 'ground') {
            _drawGroundSoft(canvas, colors[i], members[i], r);
          } else {
            canvas.drawImage(colors[i], r.topLeft, paint);
          }
        case 1:
          canvas
            ..save()
            ..translate(r.right, r.top)
            ..scale(-1, 1)
            ..drawImage(colors[i], ui.Offset.zero, paint)
            ..restore();
        case 2:
          canvas.drawImage(glows[i]!, r.topLeft, paint);
        case 3:
          final k = softGlowScale;
          final sigma = softGlowSigma * ds * k;
          canvas
            ..save()
            ..clipRect(r)
            ..translate(r.left + pad * ds * k, r.top + pad * ds * k)
            ..scale(k)
            ..drawImage(
              glows[i]!,
              ui.Offset.zero,
              ui.Paint()
                ..filterQuality = ui.FilterQuality.medium
                ..imageFilter = ui.ImageFilter.blur(
                  sigmaX: sigma / k,
                  sigmaY: sigma / k,
                ),
            )
            ..restore();
      }
    }
    final pack = _Pack(id);
    for (var p = 0; p < pageSizes.length; p++) {
      final pic = recorders[p].endRecording();
      final w = math.max(1, pageSizes[p].width.ceil());
      final h = math.max(1, pageSizes[p].height.ceil());
      pack.pages.add(await pic.toImage(w, h));
      pic.dispose();
      pack.bytes += w * h * 4;
    }
    for (final c in colors) {
      c.dispose();
    }
    for (final g in glows) {
      g?.dispose();
    }
    final regions = <int, Map<int, AtlasRegion>>{};
    for (var j = 0; j < placed.length; j++) {
      final (i, layer) = kinds[j];
      final soft = layer == 3;
      regions.putIfAbsent(i, () => {})[layer] = AtlasRegion(
        page: pack.pages[placed[j].page],
        rect: placed[j].rect,
        pixelScale: soft ? ds * softGlowScale : ds,
        origin: soft ? ui.Offset(-pad, -pad) : ui.Offset.zero,
      );
    }
    for (var i = 0; i < members.length; i++) {
      final r = regions[i]!;
      pack.frames[members[i].name] = SpriteFrame(
        info: members[i],
        color: r[0]!,
        flipped: r[1],
        glow: r[2],
        softGlow: r[3],
        hitMask: masks[i],
      );
    }
    return pack;
  }

  /// Grounds are meadow discs with a cliff side. In the world they sit on
  /// one big night meadow, so keep only the disc's top and feather its
  /// rim into the meadow (baked once, so no per-frame layer).
  void _drawGroundSoft(
    ui.Canvas canvas,
    ui.Image img,
    SpriteInfo s,
    ui.Rect r,
  ) {
    final k = r.width / s.width;
    final rx = math.min(s.anchor.dx, s.width - s.anchor.dx) * k;
    final c = r.topLeft + s.anchor * k;
    canvas.saveLayer(r, ui.Paint());
    canvas.drawImage(img, r.topLeft, ui.Paint());
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(1, 0.5)
      ..drawRect(
        ui.Rect.fromCircle(center: ui.Offset.zero, radius: rx * 2.2),
        ui.Paint()
          ..blendMode = ui.BlendMode.dstIn
          ..shader = ui.Gradient.radial(
            ui.Offset.zero,
            rx * 0.985,
            const [
              ui.Color(0xFFFFFFFF),
              ui.Color(0xFFFFFFFF),
              ui.Color(0x00FFFFFF),
            ],
            const [0, 0.72, 1],
          ),
      )
      ..restore();
    canvas.restore();
  }

  void _evictOverBudget() {
    if (bytesInUse <= budgetBytes) return;
    // Tinted copies are cheap to rebuild: drop old ones first.
    final tints = _tints.entries.toList()
      ..sort((a, b) => a.value.lastUsed.compareTo(b.value.lastUsed));
    for (final e in tints) {
      if (bytesInUse <= budgetBytes) return;
      if (_frame - e.value.lastUsed < keepFrames) break;
      _tints.remove(e.key)!.image.dispose();
    }
    final packs = _packs.values.toList()
      ..sort((a, b) => a.lastUsed.compareTo(b.lastUsed));
    for (final p in packs) {
      if (bytesInUse <= budgetBytes) return;
      if (_frame - p.lastUsed < keepFrames) break;
      evictPack(p.id);
    }
  }

  /// Frees what is over budget; the painter calls this now and then.
  void trim() => _evictOverBudget();

  /// Decodes one sprite on its own, outside the atlases (the mist tile,
  /// which is drawn as a repeating shader). The caller owns the image.
  Future<ui.Image?> loadStandalone(String name, {double? scale}) async {
    final info = manifest[name];
    if (info == null) return null;
    try {
      return await _decode(info.colorAsset, scale ?? decodeScale, info);
    } catch (_) {
      return null;
    }
  }

  // ------------------------------------------------------------ roof tint

  static String _tintKey(String name, ui.Color c) => '$name#${c.toARGB32()}';

  /// The sprite with its roof mask multiplied by [color], or null while it
  /// is being made (it is then requested; listeners hear when it lands).
  /// Cached per (sprite, colour): it only changes on level-up.
  ui.Image? tinted(String name, ui.Color color) {
    final key = _tintKey(name, color);
    final t = _tints[key];
    if (t != null) {
      t.lastUsed = _frame;
      return t.image;
    }
    if (_tintLoading.add(key)) {
      unawaited(
        _makeTint(name, color).then((img) {
          _tintLoading.remove(key);
          if (img == null) return;
          if (_disposed) {
            img.dispose();
            return;
          }
          _tints[key] = _Tint(img, _frame);
          _evictOverBudget();
          notifyListeners();
        }),
      );
    }
    return null;
  }

  /// Makes a tinted copy now (tests, or preloading a level-up).
  Future<ui.Image?> tintNow(String name, ui.Color color) async {
    tinted(name, color);
    while (_tintLoading.contains(_tintKey(name, color))) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    return _tints[_tintKey(name, color)]?.image;
  }

  int get tintCount => _tints.length;

  Future<ui.Image?> _makeTint(String name, ui.Color color) async {
    final f = frame(name);
    if (f == null || !f.info.roof) return null;
    try {
      final roof = await _decode(f.info.roofAsset, decodeScale, f.info);
      final w = f.color.rect.width.round(), h = f.color.rect.height.round();
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      final dst = ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
      canvas.drawImageRect(f.color.page, f.color.rect, dst, ui.Paint());
      // The roof, coloured, multiplied over the lit grey roof.
      canvas.saveLayer(dst, ui.Paint()..blendMode = ui.BlendMode.multiply);
      canvas.drawImageRect(
        roof,
        ui.Rect.fromLTWH(0, 0, roof.width.toDouble(), roof.height.toDouble()),
        dst,
        ui.Paint(),
      );
      canvas.drawRect(
        dst,
        ui.Paint()
          ..color = color
          ..blendMode = ui.BlendMode.srcIn,
      );
      canvas.restore();
      final pic = rec.endRecording();
      final img = await pic.toImage(w, h);
      pic.dispose();
      roof.dispose();
      return img;
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final p in _packs.values) {
      p.dispose();
    }
    _packs.clear();
    for (final t in _tints.values) {
      t.image.dispose();
    }
    _tints.clear();
    super.dispose();
  }
}
