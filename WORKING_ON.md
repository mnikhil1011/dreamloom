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
- **1.8 (easy to understand)** grows on branch `intuitive-1.8`, from `social-1.7`. Round A (see it, know what's next) is done: the mission card with chapters, one Upgrade button, signs with rates, hire figures, the Dream Theater, a calm first day. Round B is half done: Wish Fountain, Pillow Bakery, Lullaby Bandstand, Moon Clock Tower, little stars to catch, missions that point at what holds the town up, a full day away, one word "helper"; Luma speaks up only for new places; a morning show, a rest-well moment, a coloured meadow, 28 more missions; round C is next. Then round C (seven more places, helpers with character). A check build after each round.
- **Now:** 1.7.1, the second 1.7 preview (QA's #67 to #75, S10 and QA's top 5), and Test build 1.6.7 are out. Next: QA's round on 1.7.1. Not checked on a real phone yet.
- QA fixes are welcome as PRs (qa/... branches); they get merged when CI is
  green.
- In a test build, hold the version number in Settings to skip days and
  reach an island. `adb logcat | grep DREAMLOOM` shows how smoothly each
  place runs.
