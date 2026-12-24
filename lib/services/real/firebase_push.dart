import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../push_service.dart';

/// Firebase Cloud Messaging. It makes no address by itself (auto-init is
/// off in the manifest), only when the player wants notifications.
class FirebasePush implements PushService {
  const FirebasePush();

  @override
  bool get supported => true;

  @override
  Future<String?> address() async {
    try {
      final m = FirebaseMessaging.instance;
      final came = m.onRegistered.first.timeout(const Duration(seconds: 20));
      // If register() throws, nobody waits for this any more.
      came.ignore();
      await m.register();
      return await came;
    } catch (e) {
      debugPrint('Push: $e');
      return null;
    }
  }

  @override
  Future<void> forget() async {
    try {
      await FirebaseMessaging.instance.unregister();
    } catch (e) {
      debugPrint('Push: $e');
    }
  }
}
