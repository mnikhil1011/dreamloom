/// The hidden "skip ahead" menu for testers, who can't wait 45 days for an
/// island. Only test builds have it: the Test APK workflow passes
/// --dart-define=TEST_TOOLS=true, the release workflow does not, and
/// test/release_safety_test.dart checks both.
abstract final class TestTools {
  static const bool enabled = bool.fromEnvironment('TEST_TOOLS');

  /// The furthest a save can be moved ahead, in days.
  static const int maxSkipDays = 400;
}
