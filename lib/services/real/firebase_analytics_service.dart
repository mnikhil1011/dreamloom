import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../analytics_service.dart';

/// Firebase Analytics and Crashlytics. Used only when Firebase started
/// (see main.dart); otherwise [DebugAnalytics] logs to the console.
class FirebaseAnalyticsService implements AnalyticsService {
  final _analytics = FirebaseAnalytics.instance;
  final _crashlytics = FirebaseCrashlytics.instance;

  @override
  Future<void> logEvent(String name, [Map<String, Object> params = const {}]) =>
      _analytics.logEvent(name: name, parameters: params);

  @override
  Future<void> setUserProperty(String name, String value) =>
      _analytics.setUserProperty(name: name, value: value);

  @override
  Future<void> recordError(Object error, StackTrace? stack, {String? reason}) =>
      _crashlytics.recordError(error, stack, reason: reason, fatal: false);
}

/// Console-only analytics for builds without Firebase configured.
class DebugAnalytics implements AnalyticsService {
  const DebugAnalytics();

  @override
  Future<void> logEvent(
    String name, [
    Map<String, Object> params = const {},
  ]) async => debugPrint('[analytics] $name $params');

  @override
  Future<void> setUserProperty(String name, String value) async =>
      debugPrint('[analytics] user $name=$value');

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async => debugPrint('[error] $reason: $error');
}
