import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../social_service.dart';

/// The social server over Firebase: one callable function, `social`, for
/// every action (functions/src/index.ts).
class FirebaseSocial implements SocialService {
  FirebaseSocial();

  @override
  Future<void> forget() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {
      // The next call signs in anew.
    }
  }

  static const Duration patience = Duration(seconds: 15);

  @override
  Future<Object?> call(
    String action, [
    Map<String, Object?> data = const {},
  ]) async {
    try {
      final auth = FirebaseAuth.instance;
      if (auth.currentUser == null) await auth.signInAnonymously();
      final r = await FirebaseFunctions.instance
          .httpsCallable(
            'social',
            options: HttpsCallableOptions(timeout: patience),
          )
          .call<Object?>({...data, 'do': action});
      final v = r.data;
      return v is Map ? v['result'] : null;
    } catch (_) {
      // No network, App Check not ready, a busy server: ask again later.
      throw const OfflineException();
    }
  }
}
