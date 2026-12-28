import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What the home-screen widget shows: a jar that fills from [start] to
/// [full] while the player is away; empty when both are null.
class JarLook {
  const JarLook({
    this.start,
    this.full,
    required this.filling,
    required this.ready,
    required this.empty,
  });

  final DateTime? start;
  final DateTime? full;

  /// The line under it while it fills, once it is full, and before that.
  final String filling;
  final String ready;
  final String empty;
}

abstract interface class HomeWidgetService {
  Future<void> show(JarLook look);

  /// Whether this phone's launcher lets the game offer its widget.
  Future<bool> canPin();

  /// Android asks the player where to put it.
  Future<void> pin();
}

class NoHomeWidget implements HomeWidgetService {
  const NoHomeWidget();

  @override
  Future<void> show(JarLook look) async {}

  @override
  Future<bool> canPin() async => false;

  @override
  Future<void> pin() async {}
}

class FakeHomeWidget implements HomeWidgetService {
  JarLook? look;
  int pinned = 0;

  @override
  Future<void> show(JarLook look) async => this.look = look;

  @override
  Future<bool> canPin() async => true;

  @override
  Future<void> pin() async => pinned++;
}

/// Android, through JarWidget.kt. A phone that refuses anything only shows
/// an old jar; the game goes on.
class AndroidHomeWidget implements HomeWidgetService {
  const AndroidHomeWidget([
    this._channel = const MethodChannel('com.dreamloom.idle/widget'),
  ]);

  final MethodChannel _channel;

  Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } catch (e) {
      debugPrint('Widget: $e');
      return null;
    }
  }

  @override
  Future<void> show(JarLook look) => _call<void>('show', {
    'start': look.start?.millisecondsSinceEpoch ?? 0,
    'full': look.full?.millisecondsSinceEpoch ?? 0,
    'filling': look.filling,
    'ready': look.ready,
    'empty': look.empty,
  });

  @override
  Future<bool> canPin() async => await _call<bool>('canPin') ?? false;

  @override
  Future<void> pin() => _call<void>('pin');
}
