import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../world/sprite_bank.dart' show AssetBytesLoader, rootBundleLoader;

/// The rendered sprites the minigames and the Companion Nook draw on a
/// canvas: decoded once, kept while the app runs (a few hundred KB).
///
/// The world's SpriteBank packs whole districts into atlases; these
/// screens need a dozen small frames, so they decode them on their own.
/// Painters draw a vector stand-in until an image has loaded, so nothing
/// waits on decoding.
class MiniArt extends ChangeNotifier {
  MiniArt({AssetBytesLoader? loader}) : _loader = loader ?? rootBundleLoader;

  /// The app's shared cache. Tests may replace it (e.g. with a file
  /// loader) and preload.
  static MiniArt instance = MiniArt();

  final AssetBytesLoader _loader;
  final _images = <String, ui.Image>{};
  final _loading = <String, Future<void>>{};
  final _failed = <String>{};

  /// The folder of a sprite under assets/3d/webp/.
  static String folderOf(String name) {
    if (name.startsWith('luma_')) return 'luma';
    if (name.startsWith('moment_')) return 'moments';
    if (name.startsWith('mistling_')) return 'edge';
    if (name.startsWith('mist_')) return 'fx';
    return 'companions';
  }

  static String assetOf(String name) =>
      'assets/3d/webp/${folderOf(name)}/$name.webp';

  /// The decoded image, or null while loading (or if it failed).
  ui.Image? operator [](String name) => _images[name];

  bool has(String name) => _images.containsKey(name);

  /// Frame [t] seconds into the loop [frames] at [fps].
  ui.Image? frameAt(List<String> frames, double t, {double fps = 8}) {
    if (frames.isEmpty) return null;
    final i = (t * fps).floor() % frames.length;
    return _images[frames[i < 0 ? i + frames.length : i]];
  }

  /// Starts loading [names]; completes when all are decoded or failed.
  Future<void> ensure(Iterable<String> names) => Future.wait([
    for (final n in names)
      if (!_images.containsKey(n) && !_failed.contains(n))
        _loading[n] ??= _load(n),
  ]);

  Future<void> _load(String name) async {
    try {
      final bytes = await _loader(assetOf(name));
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      _images[name] = frame.image;
      notifyListeners();
    } catch (_) {
      _failed.add(name);
    } finally {
      _loading.remove(name);
    }
  }
}

/// Sprite frame lists used by the minigames and the Nook.
abstract final class MiniSprites {
  static List<String> _frames(String base, int n) => [
    for (var i = 0; i < n; i++) '${base}_$i',
  ];

  static final lumaHover = _frames('luma_idle', 8);
  static final stormPuff = _frames('moment_nightmare', 4);
  static List<String> mistling(String kind) => _frames('mistling_$kind', 4);

  /// The sprite base of an engine companion id ("boo_hum" -> "boohum").
  static String companionBase(String id) => id.replaceAll('_', '');
  static List<String> companionFloat(String id) =>
      _frames('${companionBase(id)}_idle', 6);
  static String companionPortrait(String id) => '${companionBase(id)}_portrait';
  static String companionPortraitAsset(String id) =>
      MiniArt.assetOf(companionPortrait(id));

  static final run = [...lumaHover, ...stormPuff, 'luma_happy', 'mist_puff'];
  static final bottle = [
    for (final k in ['wisp', 'puff', 'kitten']) ...mistling(k),
    'luma_point',
    'luma_happy',
  ];
}
