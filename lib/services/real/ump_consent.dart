import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart' as gma;

import '../consent_service.dart';

/// Google's User Messaging Platform, shipped inside google_mobile_ads.
/// On every launch: update consent info, show the form if required, and
/// only then let the ads SDK start.
class UmpConsent implements ConsentService {
  UmpConsent({this.debugGeography});

  /// Set with --dart-define=CONSENT_DEBUG_EEA=true to pretend to be in the
  /// EEA when testing (manual checklist).
  final gma.DebugGeography? debugGeography;

  bool _canRequestAds = false;
  bool _optionsRequired = false;

  @override
  bool get canRequestAds => _canRequestAds;

  @override
  bool get privacyOptionsRequired => _optionsRequired;

  @override
  Future<void> gather() async {
    final params = gma.ConsentRequestParameters(
      consentDebugSettings: debugGeography == null
          ? null
          : gma.ConsentDebugSettings(debugGeography: debugGeography),
    );
    final updated = Completer<void>();
    gma.ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () => updated.complete(),
      (error) => updated.complete(),
    );
    await updated.future;
    final shown = Completer<void>();
    gma.ConsentForm.loadAndShowConsentFormIfRequired((_) => shown.complete());
    await shown.future;
    await _refresh();
  }

  Future<void> _refresh() async {
    final info = gma.ConsentInformation.instance;
    _canRequestAds = await info.canRequestAds();
    _optionsRequired =
        await info.getPrivacyOptionsRequirementStatus() ==
        gma.PrivacyOptionsRequirementStatus.required;
  }

  @override
  Future<void> showPrivacyOptions() async {
    final done = Completer<void>();
    gma.ConsentForm.showPrivacyOptionsForm((_) => done.complete());
    await done.future;
    await _refresh();
  }
}
