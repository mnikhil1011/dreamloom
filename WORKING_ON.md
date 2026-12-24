# Working on (main builder session)

So parallel sessions (e.g. QA) can avoid clashing edits. Updated as work moves.

- **Done for 1.6:** the three islands, festivals and missions on them, the
  180-day balance run in CI, QA's five findings from 1.5, every town screen
  checked at all sizes (test/ui/all_sizes_test.dart).
- **Done for 1.6.2 (docs/DIRECTION.md):** painted sceneries for the three
  islands and the world map, menus as pictures, keepers' story lines, a
  sound of its own for each island. Before and after in docs/rework/.
- **Done for the launch plan and the earning plan (1.6.3):** ten optional ad
  offers, three island packs, a small star pack, the Night Pass (₹49 a season from 1.6.4) and the Midnight Pass (₹149),
  Opening Night, the What's next page, a daily chest that waits, remote
  tuning, new-player milestones, surveys, the review prompt, own sounds for
  claims, chests, lanterns and skills, scenes that rest at 30 frames when
  nobody touches the screen, the store page.
- **1.7 social** grows on branch `social-1.7`, switched off by default. Done
  there: profiles, friends, blocking, staged invites, gifts, visits, league, clans, chat, safety, account deletion,
  the Friends button on the map, notifications. Next: QA on the branch, then a real server.
  Fixes for 1.6 go to main.
- **Merged from QA:** #56 to #60, #63 to #66.
- **Now:** Test build 1.6.7 (QA's five from 1.6.5). The second 1.7 preview waits until QA is done with the first; QA's #67 to #75 and the rest of S10 (dots for help, clan and league notifications) are already on `social-1.7` for it. Not checked on a real phone yet.
- QA fixes are welcome as PRs (qa/... branches); they get merged when CI is
  green.
- In a test build, hold the version number in Settings to skip days and
  reach an island. `adb logcat | grep DREAMLOOM` shows how smoothly each
  place runs.
