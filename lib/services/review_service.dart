import 'package:flutter/services.dart';

/// The store's own review window. Play decides whether it shows and never
/// says so; the game asks at a happy moment and carries on.
abstract interface class ReviewService {
  Future<void> ask();
}

class PlayReview implements ReviewService {
  const PlayReview();

  static const _channel = MethodChannel('com.dreamloom.idle/review');

  @override
  Future<void> ask() async {
    try {
      await _channel.invokeMethod<void>('ask');
    } on PlatformException {
      // No Play Store, or no network: nothing to show.
    } on MissingPluginException {
      // Tests and other platforms.
    }
  }
}

class FakeReview implements ReviewService {
  int asked = 0;

  @override
  Future<void> ask() async => asked++;
}
