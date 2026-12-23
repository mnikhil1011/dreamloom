# Working on (main builder session)

So parallel sessions (e.g. QA) can avoid clashing edits. Updated as work moves.

- **Done for 1.6:** the three islands, festivals and missions on them, the
  180-day balance run in CI, QA's five findings from 1.5, every town screen
  checked at all sizes (test/ui/all_sizes_test.dart).
- **Now:** Test build 1.6.1 is published (six versions pass) and waits for
  QA's playtest. Not checked on a real phone yet.
- QA fixes are welcome as PRs (qa/... branches); they get merged when CI is
  green.
- In a test build, hold the version number in Settings to skip days and
  reach an island. `adb logcat | grep DREAMLOOM` shows how smoothly each
  place runs.
