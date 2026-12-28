import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' show DebugGeography;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/game_controller.dart';
import 'config/social.dart';
import 'config/balance.dart';
import 'config/test_tools.dart';
import 'core/clock.dart';
import 'services/analytics_service.dart';
import 'services/device_services.dart';
import 'services/frame_log.dart';
import 'services/invite_service.dart';
import 'services/practice_social.dart';
import 'services/social_service.dart';
import 'services/home_widget_service.dart';
import 'services/nudge_service.dart';
import 'services/real/admob_ads.dart';
import 'services/real/device_impls.dart';
import 'services/real/firebase_analytics_service.dart';
import 'services/real/firebase_invites.dart';
import 'services/push_service.dart';
import 'services/real/firebase_push.dart';
import 'services/real/firebase_social.dart';
import 'services/real/music_players.dart';
import 'services/music_service.dart';
import 'services/real/play_billing.dart';
import 'services/real/ump_consent.dart';
import 'services/cloud_save.dart';
import 'services/real/remote_tuning.dart';
import 'services/review_service.dart';
import 'services/save_service.dart';
import 'services/services.dart';

/// Firebase settings, passed with --dart-define (see
/// config/release.env.example). These identify the Firebase project; they
/// are not secrets, but they stay out of git so the repo works for anyone.
abstract final class FirebaseConfig {
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const senderId = String.fromEnvironment('FIREBASE_SENDER_ID');

  static bool get present =>
      apiKey.isNotEmpty && appId.isNotEmpty && projectId.isNotEmpty;

  static FirebaseOptions get options => const FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: senderId,
    projectId: projectId,
  );
}

Future<bool> _startFirebase() async {
  if (!FirebaseConfig.present) return false;
  try {
    await Firebase.initializeApp(options: FirebaseConfig.options);
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kReleaseMode
          ? const AndroidPlayIntegrityProvider()
          : const AndroidDebugProvider(),
    );
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    return true;
  } catch (e) {
    debugPrint('Firebase not started: $e');
    return false;
  }
}

/// Used when Firebase isn't configured: invites simply stay offline.
class OfflineInvites implements InviteService {
  @override
  Future<String?> ensureCode() async => null;
  @override
  Future<String?> installReferrerCode() async => null;
  @override
  Future<ApplyCodeResult> applyCode(String code, InviteSource source) async =>
      ApplyCodeResult.queued;
  @override
  Future<void> reportFirstDawn() async => throw const OfflineException();
  @override
  Future<InviteStatus?> status() async => null;
  @override
  Future<void> claimRewards(int friends) async {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Draw under the status and navigation bars on every Android version
  // (forced from Android 15 anyway); screens pad with the safe area.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final firebase = await _startFirebase();
  if (firebase) await RemoteTuning.start();
  final AnalyticsService analytics = firebase
      ? FirebaseAnalyticsService()
      : const DebugAnalytics();
  final cloud = PlayGamesCloudSave();
  final services = Services(
    clock: const SystemClock(),
    random: DartRandomSource(),
    // On the phone first; a copy in Play Games saved games when signed in.
    save: CloudBackedSaveService(
      local: FileSaveService(getApplicationDocumentsDirectory),
      cloud: cloud,
      clock: const SystemClock(),
      resetFlag: FileResetFlag(getApplicationDocumentsDirectory),
    ),
    cloud: cloud,
    nudges: const AndroidNudges(),
    homeWidget: const AndroidHomeWidget(),
    review: const PlayReview(),
    analytics: analytics,
    ads: AdMobAds(),
    consent: UmpConsent(
      debugGeography: const bool.fromEnvironment('CONSENT_DEBUG_EEA')
          ? DebugGeography.debugGeographyEea
          : null,
    ),
    billing: PlayBilling(consumables: Balance.consumableProducts),
    audio: GameAudio(),
    haptics: const SystemHaptics(),
    share: const SystemShare(),
    invites: firebase ? FirebaseInvites() : OfflineInvites(),
    // Test builds have no server: Dreamfolk stand in, and say so.
    social: firebase
        ? FirebaseSocial()
        : TestTools.enabled
        ? PracticeSocial()
        : const OfflineSocial(),
    push: firebase && Social.on ? const FirebasePush() : const NoPush(),
    music: MusicService(players: AudioplayersLoopPlayer.create),
  );
  final container = ProviderContainer(
    overrides: [servicesProvider.overrideWithValue(services)],
  );
  if (TestTools.enabled) {
    FrameLog(
      () => container.read(gameProvider).game?.islands.place?.name ?? 'town',
    ).attach();
  }
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const DreamloomApp(),
    ),
  );
}
