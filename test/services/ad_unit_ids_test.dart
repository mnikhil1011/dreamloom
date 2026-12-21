import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/services/real/admob_ads.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const testId = 'ca-app-pub-3940256099942544/5224354917';

  test('non-release builds always use Google test ad units', () {
    for (final p in AdPlacement.values) {
      expect(AdUnitIds.forPlacement(p, release: false), testId);
    }
  });

  test('without dart-defines even release uses the test units', () {
    expect(AdUnitIds.usingTestIds, isTrue);
    for (final p in AdPlacement.values) {
      expect(AdUnitIds.forPlacement(p, release: true), testId);
    }
  });

  test('failed ad loads back off from 30 s to at most 10 min', () {
    expect(AdMobAds.retryDelay(1), const Duration(seconds: 30));
    expect(AdMobAds.retryDelay(2), const Duration(seconds: 60));
    expect(AdMobAds.retryDelay(4), const Duration(seconds: 240));
    expect(AdMobAds.retryDelay(5), const Duration(seconds: 480));
    expect(AdMobAds.retryDelay(6), const Duration(minutes: 10));
    expect(AdMobAds.retryDelay(50), const Duration(minutes: 10));
  });
}
