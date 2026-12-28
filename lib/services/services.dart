import '../core/clock.dart';
import 'ads_service.dart';
import 'analytics_service.dart';
import 'audio_service.dart';
import 'billing_service.dart';
import 'cloud_save.dart';
import 'consent_service.dart';
import 'device_services.dart';
import 'home_widget_service.dart';
import 'invite_service.dart';
import 'music_service.dart';
import 'nudge_service.dart';
import 'push_service.dart';
import 'review_service.dart';
import 'save_service.dart';
import 'practice_social.dart';
import 'social_service.dart';

/// Every outside dependency of the game, injected once at start-up.
/// main.dart builds the real set; tests build [Services.fake].
class Services {
  Services({
    required this.clock,
    required this.random,
    required this.save,
    required this.analytics,
    required this.ads,
    required this.consent,
    required this.billing,
    required this.audio,
    required this.haptics,
    required this.share,
    required this.invites,
    this.cloud = const NoCloudSave(),
    this.social = const OfflineSocial(),
    this.nudges = const NoNudges(),
    this.homeWidget = const NoHomeWidget(),
    this.push = const NoPush(),
    ReviewService? review,
    MusicService? music,
    this.storeUrl = defaultStoreUrl,
    this.autoTick = true,
  }) : music = music ?? silentMusic(),
       review = review ?? FakeReview();

  /// Music that plays nothing (tests, and anywhere no player is set).
  static MusicService silentMusic() =>
      MusicService(players: FakeLoopPlayer.new, autoTick: false);

  static const String defaultStoreUrl =
      'https://play.google.com/store/apps/details?id=com.dreamloom.idle';

  factory Services.fake({
    Clock? clock,
    RandomSource? random,
    SaveService? save,
    AnalyticsService? analytics,
    AdsService? ads,
    ConsentService? consent,
    BillingService? billing,
    AudioService? audio,
    HapticsService? haptics,
    ShareService? share,
    InviteService? invites,
    CloudSave? cloud,
    SocialService? social,
    NudgeService? nudges,
    HomeWidgetService? homeWidget,
    PushService? push,
    ReviewService? review,
    MusicService? music,
    bool autoTick = false,
  }) => Services(
    clock: clock ?? FakeClock(DateTime(2027, 3, 10, 12)),
    random: random ?? const FixedRandomSource(0.5),
    save: save ?? MemorySaveService(),
    analytics: analytics ?? FakeAnalytics(),
    ads: ads ?? FakeAds(),
    consent: consent ?? FakeConsent(),
    billing: billing ?? FakeBilling(),
    audio: audio ?? FakeAudio(),
    haptics: haptics ?? FakeHaptics(),
    share: share ?? FakeShare(),
    invites: invites ?? FakeInviteService(),
    cloud: cloud ?? const NoCloudSave(),
    social: social ?? PracticeSocial(),
    nudges: nudges ?? const NoNudges(),
    homeWidget: homeWidget ?? const NoHomeWidget(),
    push: push ?? const NoPush(),
    review: review,
    music: music,
    autoTick: autoTick,
  );

  final Clock clock;
  final NudgeService nudges;

  /// The dream jar on the phone's own home screen (1.9).
  final HomeWidgetService homeWidget;

  /// What the server may send, once the player wants it.
  final PushService push;
  final ReviewService review;
  final RandomSource random;
  final SaveService save;
  final AnalyticsService analytics;
  final AdsService ads;
  final ConsentService consent;
  final BillingService billing;
  final AudioService audio;
  final HapticsService haptics;
  final ShareService share;
  final InviteService invites;

  /// Friends and everything between players (1.7).
  final SocialService social;

  /// Play Games saved games. The save service keeps it up to date; the
  /// settings screen uses it to sign in.
  final CloudSave cloud;

  /// The night's lullaby and ambience (layers, Harbour water, ducking).
  final MusicService music;

  /// Play Store link used when sharing an invite.
  final String storeUrl;

  /// Whether the controller runs its own 10 Hz timer. Tests drive time by
  /// hand instead.
  final bool autoTick;
}
