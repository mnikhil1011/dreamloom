/// Google's consent tool (UMP). Only players in the EEA, UK and Switzerland
/// see a form; [gather] must finish before the ads SDK starts.
abstract interface class ConsentService {
  /// Updates consent info and shows the form if required.
  Future<void> gather();

  /// Whether ads may be requested now.
  bool get canRequestAds;

  /// Whether Settings must show the "Privacy choices" button.
  bool get privacyOptionsRequired;

  /// Re-opens the consent form from Settings.
  Future<void> showPrivacyOptions();
}

class FakeConsent implements ConsentService {
  FakeConsent({this.canRequestAds = true, this.privacyOptionsRequired = false});

  @override
  bool canRequestAds;

  @override
  bool privacyOptionsRequired;

  int gathered = 0;
  int optionsShown = 0;

  @override
  Future<void> gather() async => gathered++;

  @override
  Future<void> showPrivacyOptions() async => optionsShown++;
}
