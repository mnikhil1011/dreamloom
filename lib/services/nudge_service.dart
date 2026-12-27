import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../game/engine/nudges.dart';
import '../core/i18n.dart';

/// Phone notifications, behind an interface so tests can see the plan.
abstract interface class NudgeService {
  /// Whether this phone can show notifications at all.
  bool get supported;

  /// Android's own permission (its prompt on Android 13 and later).
  /// True when notifications may be shown.
  Future<bool> requestPermission();

  /// Replaces everything scheduled with [nudges].
  Future<void> schedule(List<Nudge> nudges);

  /// Where the notification that opened the game leads ([Nudge.place]);
  /// told once, null when the player came by themselves.
  Future<String?> opened();
}

class NoNudges implements NudgeService {
  const NoNudges();

  @override
  bool get supported => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> schedule(List<Nudge> nudges) async {}

  @override
  Future<String?> opened() async => null;
}

class FakeNudges implements NudgeService {
  bool allow = true;
  int asked = 0;
  List<Nudge> scheduled = const [];

  @override
  bool get supported => true;

  @override
  Future<bool> requestPermission() async {
    asked++;
    return allow;
  }

  @override
  Future<void> schedule(List<Nudge> nudges) async => scheduled = nudges;

  /// The next answer of [opened].
  String? tapped;

  @override
  Future<String?> opened() async {
    final t = tapped;
    tapped = null;
    return t;
  }
}

/// Android, through NudgeBridge.kt. A phone that refuses anything here
/// only misses a notification; the game goes on.
class AndroidNudges implements NudgeService {
  const AndroidNudges([
    this._channel = const MethodChannel('com.dreamloom.idle/nudges'),
  ]);

  final MethodChannel _channel;

  @override
  bool get supported => true;

  @override
  Future<bool> requestPermission() async {
    try {
      return await _channel.invokeMethod<bool>('ask') ?? false;
    } catch (e) {
      debugPrint('Notifications: $e');
      return false;
    }
  }

  @override
  Future<void> schedule(List<Nudge> nudges) async {
    try {
      await _channel.invokeMethod<void>('schedule', [
        for (final n in nudges)
          {
            'id': n.kind.index,
            'at': n.at.millisecondsSinceEpoch,
            'title': tr(n.title),
            'body': tr(n.body),
            'until': ?n.until?.millisecondsSinceEpoch,
            'place': ?n.place,
          },
      ]);
    } catch (e) {
      debugPrint('Notifications: $e');
    }
  }

  @override
  Future<String?> opened() async {
    try {
      return await _channel.invokeMethod<String>('opened');
    } catch (e) {
      debugPrint('Notifications: $e');
      return null;
    }
  }
}
