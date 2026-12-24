import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

import '../../config/tuning.dart';

/// Firebase Remote Config, for [Tuning] alone. A value fetched today is
/// used from the next start on, so nothing changes under a player's hands
/// and a start never waits for the network.
abstract final class RemoteTuning {
  static Future<void> start() async {
    final c = FirebaseRemoteConfig.instance;
    try {
      await c.setDefaults({for (final k in Tuning.all) k.key: k.base});
      await c.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 20),
          minimumFetchInterval: const Duration(hours: 6),
        ),
      );
      await c.activate().timeout(const Duration(seconds: 1));
    } catch (e) {
      debugPrint('Remote values not ready: $e');
    }
    try {
      Tuning.apply({
        for (final k in Tuning.all)
          if (c.getValue(k.key).source == ValueSource.valueRemote)
            k.key: c.getDouble(k.key),
      });
    } catch (e) {
      debugPrint('Remote values not read: $e');
    }
    unawaited(c.fetch().catchError((Object e) => debugPrint('Remote: $e')));
  }
}
