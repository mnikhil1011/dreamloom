import 'package:flutter/services.dart';

/// Website links and the version label. The site is the GitHub Pages site
/// built from docs/ (see RELEASE.md); override with
/// --dart-define=SITE_URL=https://... if it lives elsewhere.
abstract final class Links {
  static const site = String.fromEnvironment(
    'SITE_URL',
    defaultValue: 'https://dreamloom-game.github.io',
  );
  static const privacyPolicy = '$site/privacy.html';
  static const support = '$site/support.html';
  static const version = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0',
  );

  static const _channel = MethodChannel('com.dreamloom.idle/links');

  /// Opens a link in the browser through a tiny Android bridge
  /// (MainActivity.kt), so no extra package is needed.
  static Future<void> open(String url) async {
    try {
      await _channel.invokeMethod<void>('open', url);
    } on MissingPluginException {
      // Tests and unsupported platforms: nothing to open.
    } on PlatformException {
      // No browser installed; ignore.
    }
  }
}
