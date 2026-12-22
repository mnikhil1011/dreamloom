import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../world/sprite_bank.dart';

/// Builds the world's sprite bank. The app reads the manifest from the
/// bundle at the device's quality; tests override it with a fake.
typedef SpriteBankLoader = Future<SpriteBank> Function();

final spriteBankLoaderProvider = Provider<SpriteBankLoader>(
  (ref) =>
      () async => SpriteBank.load(quality: await DeviceQuality.detect()),
);

/// Picks the sprite decode quality from the phone: low on Android 7 and
/// on small-RAM phones, high on big ones, normal otherwise. Asks
/// MainActivity once (`com.dreamloom.idle/device`); anything unexpected
/// (no answer, another platform, a test) means normal.
abstract final class DeviceQuality {
  static const channel = MethodChannel('com.dreamloom.idle/device');

  static SpriteQuality? _cached;

  static Future<SpriteQuality> detect() async {
    final c = _cached;
    if (c != null) return c;
    SpriteQuality q;
    try {
      final info = await channel
          .invokeMapMethod<String, Object?>('info')
          .timeout(const Duration(seconds: 2));
      q = pick(
        sdk: (info?['sdk'] as num?)?.toInt() ?? 0,
        totalRam: (info?['totalRam'] as num?)?.toInt() ?? 0,
        lowRam: info?['lowRam'] == true,
      );
    } catch (e) {
      debugPrint('Device info unavailable ($e): normal sprites');
      q = SpriteQuality.normal;
    }
    return _cached = q;
  }

  /// The rule: Android 7 (API 24-25), a "low RAM" device or under 3 GB:
  /// low. 6 GB and up: high. [sdk] or [totalRam] of 0 means unknown.
  static SpriteQuality pick({
    required int sdk,
    required int totalRam,
    required bool lowRam,
  }) {
    const gb = 1 << 30;
    if (lowRam || (sdk > 0 && sdk <= 25)) return SpriteQuality.low;
    if (totalRam > 0 && totalRam < 3 * gb) return SpriteQuality.low;
    if (totalRam >= 6 * gb) return SpriteQuality.high;
    return SpriteQuality.normal;
  }
}
