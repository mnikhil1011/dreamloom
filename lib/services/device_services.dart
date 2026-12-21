import 'package:flutter/services.dart';

/// Haptic feedback, behind an interface so tests can count calls.
abstract interface class HapticsService {
  Future<void> light();
  Future<void> medium();
}

class SystemHaptics implements HapticsService {
  const SystemHaptics();

  @override
  Future<void> light() => HapticFeedback.lightImpact();

  @override
  Future<void> medium() => HapticFeedback.mediumImpact();
}

class FakeHaptics implements HapticsService {
  int light_ = 0;
  int medium_ = 0;

  @override
  Future<void> light() async => light_++;

  @override
  Future<void> medium() async => medium_++;
}

/// The phone's share sheet.
abstract interface class ShareService {
  Future<bool> share(String text);
}

class FakeShare implements ShareService {
  final shared = <String>[];

  @override
  Future<bool> share(String text) async {
    shared.add(text);
    return true;
  }
}
