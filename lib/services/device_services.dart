import 'package:flutter/services.dart';

/// Haptic feedback, behind an interface so tests can count calls.
abstract interface class HapticsService {
  /// The phone's own click: a tap, a buy.
  Future<void> light();

  /// A doubling, a new helper.
  Future<void> medium();

  /// Once, for the biggest moments.
  Future<void> heavy();
}

class SystemHaptics implements HapticsService {
  const SystemHaptics();

  @override
  Future<void> light() => HapticFeedback.selectionClick();

  @override
  Future<void> medium() => HapticFeedback.mediumImpact();

  @override
  Future<void> heavy() => HapticFeedback.heavyImpact();
}

class FakeHaptics implements HapticsService {
  int light_ = 0;
  int medium_ = 0;

  @override
  Future<void> light() async => light_++;

  @override
  Future<void> medium() async => medium_++;

  int heavy_ = 0;

  @override
  Future<void> heavy() async => heavy_++;
}

/// The phone's share sheet.
abstract interface class ShareService {
  Future<bool> share(String text);

  /// A picture (PNG) with a line of text.
  Future<bool> sharePicture(Uint8List png, String text);
}

class FakeShare implements ShareService {
  final shared = <String>[];
  final pictures = <Uint8List>[];

  @override
  Future<bool> sharePicture(Uint8List png, String text) async {
    pictures.add(png);
    return share(text);
  }

  @override
  Future<bool> share(String text) async {
    shared.add(text);
    return true;
  }
}
