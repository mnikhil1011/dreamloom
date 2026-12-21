# Working on (main builder session)

So parallel sessions (e.g. QA) can avoid clashing edits. Updated as work moves.

- **Now:** launch-crash fix (android/app/proguard-rules.pro) and the APK
  smoke gate (.github/workflows/*, tool/apk_smoke.sh, tool/check_apk.sh).
- **Next, big redesigns (please avoid editing these files):**
  - Town art v2, mainly modern 2.5D: lib/ui/town/*, lib/ui/widgets/town_scene.dart,
    tool/gen_sprites.py, assets/sprites/.
  - Content depth: lib/config/balance.dart, lib/game/** (model, engine), new
    screens under lib/ui/screens/.
- QA fixes elsewhere are welcome as PRs (qa/... branches); they get merged
  when CI is green.
