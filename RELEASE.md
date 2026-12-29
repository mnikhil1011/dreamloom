# Releasing Dreamloom

Everything secret (upload key, passwords, real ad IDs, Firebase settings)
stays out of git: `android/key.properties`, `*.jks`, `config/release.env`
are git-ignored.

## 0. Tools
Flutter 3.50 (stable) and JDK 21 (the Android build tools need Java 21).

## 1. Upload key (once, on your own computer)
```
keytool -genkey -v -keystore ~/dreamloom-upload.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias upload
```
Choose the password yourself. Back up the `.jks` file and the password
somewhere safe (a password manager plus an offline copy). Turn on **Play
App Signing** when you create the app, so a lost upload key can be reset.

Create `android/key.properties` (never commit it):
```
storeFile=/full/path/to/dreamloom-upload.jks
storePassword=...
keyAlias=upload
keyPassword=...
admobAppId=ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY
```
`admobAppId` is the AdMob **app** ID (with `~`). Debug builds always use
Google's test app ID.

## 2. Firebase (invites, analytics, crash reports)
```
npm install -g firebase-tools
firebase login
firebase projects:create dreamloom-<something-unique>
firebase use dreamloom-<something-unique>
firebase apps:create android "Dreamloom" --package-name com.dreamloom.idle
firebase apps:sdkconfig android      # shows api key, app id, sender id
```
In the Firebase console:
- Upgrade to the **Blaze** plan and set a budget alert (a few hundred rupees).
- Build > Authentication > Sign-in method: enable **Anonymous**.
- Build > Firestore Database: create it (production mode; the rules below lock it).
- App Check: register the Android app with **Play Integrity**, pasting the
  **app signing** SHA-256 from Play Console > Setup > App signing (and the
  upload key's SHA-256 for internal testing). For debug builds, add the
  debug token printed in logcat.
- Analytics and Crashlytics need no extra setup.

Deploy the invite server and the locked-down rules:
```
cd functions && npm ci && npm test && cd ..
firebase deploy --only functions,firestore
```
This also sets the rules that delete old chat rooms and reports by themselves.

### Switching on the social features (1.7)
Everything between players is off unless the build has `SOCIAL=true` in
`config/release.env`. Before that:
1. Deploy the server (above). Notifications need nothing more: Cloud
   Messaging is on in every Firebase project.
2. Moderation: enable **Google** under Authentication > Sign-in method, and
   add the website's address under Settings > Authorised domains. In
   Firestore create the document `config/admins` with a field `emails`
   (array of strings) holding the Google address that may review. Never put
   that address into this repo.
3. In Project settings add a **Web app**, open `review.html` on the website
   and paste its settings once. Look at the reports every day.
4. More words for the filter: document `config/filter`, field `words`.
5. Publish the new `privacy.html` and `delete.html`, and give the answers of
   `store/play_console_forms.md` in Play Console (content rating, Data
   safety, account deletion, user-generated content) before the first build
   with chat goes out.

## 3. Release settings
```
cp config/release.env.example config/release.env
```
Fill in the AdMob rewarded ad unit IDs, the Firebase values from
`firebase apps:sdkconfig android`, and `SITE_URL`.

## 4. Website (privacy policy + app-ads.txt)
AdMob reads `app-ads.txt` only from the **root** of the developer website,
so publish `docs/` as a GitHub *user* site:
1. Create a public repo named `YOUR-GITHUB-NAME.github.io`.
2. Run `python3 tool/build_site.py your-support@email` to put your contact
   email into `docs/privacy.html`, `docs/support.html` and `docs/delete.html`.
3. Put your AdMob publisher ID (`pub-...`) into `docs/app-ads.txt`.
4. Copy the contents of `docs/` into that repo and push. Pages serves it at
   `https://YOUR-GITHUB-NAME.github.io`.

Use that address as the website and `…/privacy.html` as the privacy policy
in Play Console, and as `SITE_URL` in `config/release.env`.

## 5. Build the signed bundle
Before each release raise the version in `pubspec.yaml`. The versionCode
is `major*10000 + minor*100 + patch`, so `1.0.1` is `version: 1.0.1+10001`
and `1.1.0` is `version: 1.1.0+10100`; `tool/check_version.sh` (run by CI)
enforces it. Branches and tags are described in ROADMAP.md.
```
flutter clean
flutter pub get
flutter test
flutter build appbundle --release --dart-define-from-file=config/release.env
```
The bundle is at `build/app/outputs/bundle/release/app-release.aab`.

**The first upload, before AdMob and Firebase exist:** run "Test APK" with
"play" switched on. Its release then also holds
`dreamloom-google-play-<version>.zip`: the bundle, unsigned, with steps and a
script (`tool/play_signing/`) that makes the upload key and signs on your own
computer. It uses test ads, so it is for the test tracks only.

**Without Android Studio:** the "Release bundle" GitHub Actions workflow
builds it in the cloud. Add these repository secrets (Settings > Secrets and
variables > Actions): `UPLOAD_KEYSTORE_BASE64` (`base64 -w0 dreamloom-upload.jks`),
`UPLOAD_STORE_PASSWORD`, `UPLOAD_KEY_PASSWORD`, `ADMOB_APP_ID`, and
`RELEASE_ENV` (the whole contents of `config/release.env`). Then run the
workflow from the Actions tab and download the `.aab` artifact.

## 6. Play Console, in order
1. Developer account (US$25, ID check, verify a phone).
2. Payments profile; enrol in the 15% service fee tier.
3. Create the app: "Dreamloom: Idle Dream Town", English, Game, Free.
4. App content: paste the answers from `store/play_console_forms.md`.
5. Store listing: `store/listing.md`, `store/description.txt`, icon, feature graphic, screenshots.
6. Internal testing: upload the `.aab`, add yourself, install, check a test ad and a licence-tester purchase.
7. Create the products and ad units from `store/products.md`.
8. Closed test: 12+ testers opted in for 14 days in a row.
9. Apply for production; then link the app in AdMob.
10. Production: staged rollout 20%, watch crashes and reviews 2–3 days, then 100%.

## Release checklist
- [ ] CI green (format, analyze, tests, coverage ≥ 90% of lib/game, simulator, functions)
- [ ] `version:` raised in pubspec.yaml
- [ ] `config/release.env` has real ad unit IDs and Firebase values; `key.properties` has the real AdMob app ID
- [ ] Bundle built with `--dart-define-from-file=config/release.env`
- [ ] Invite server deployed (`firebase deploy --only functions,firestore`)
- [ ] Manual checks on a phone (SPEC.md "Manual checklist on real phones"):
      airplane mode, kill mid-purchase, pending payment, clock changes,
      reinstall restore, consent form with `--dart-define=CONSENT_DEBUG_EEA=true`,
      mute settings, largest font size, 360 dp screen
- [ ] Pre-launch report: no crashes or accessibility errors
- [ ] `docs/app-ads.txt` published with your publisher ID

## Test APK for trying the game on a phone

Actions tab > "Test APK" > Run workflow, with a build number. It runs the
tests, builds a release-mode APK signed with the debug key (test ads,
Firebase off, no secrets) and attaches it to a pre-release named
"Test build N". Open that release page on the phone to download and install.
With "publish" switched off it stops after the check on the emulators; run it
again with that run's id in "from_run" to publish the very same APK.

## Cloud save (Google Play Games)
Cloud save is off until the build has a Play Games project id:
1. In Play Console, open Play Games Services > Setup and management >
   Configuration. Create the project (use the existing app), and turn on
   **Saved games**.
2. Add OAuth credentials for the Android app with the release signing
   key's SHA-1 (and the upload key's) as Play Console explains.
3. Copy the project id (a long number) and either pass
   `-PPLAY_GAMES_APP_ID=<id>` to Gradle or put `playGamesAppId=<id>` in
   `android/key.properties`. It is not a secret.
Without the id the app runs exactly as before: saves stay on the phone and
Settings shows no Cloud save row. The APK smoke check covers both.

## Test builds: one fixed, public test key
Test builds are signed with one fixed test key, so each test build installs
over the last and keeps progress. That way testers and friends can update
without losing anything.

- **Where it lives:** `android/test-signing/dreamloom-test-public.jks`
  (alias and both passwords `dreamloom-test`). Certificate SHA-256:
  `24:19:2F:B3:AE:11:11:23:E2:58:CC:2D:16:40:34:ED:C6:A6:D2:89:B0:B4:AB:17:3F:66:87:55:3D:D0:49:45`.
- **This key is public.** The repo is public, so anyone can sign an APK with
  it that installs as an update over a Dreamloom *test* build and reads its
  save. The owner accepted this so test builds can be shared without a
  laptop. Install test builds only from this repo's releases.
- **Never for the Play Store.** Store builds use the separate upload key
  (above). Three guards stop a mix-up:
  - `build.gradle.kts` refuses a release key file under `test-signing/`;
  - `release.yml` fails if the APK carries this certificate;
  - `test-apk.yml` fails if a test build carries any other certificate.
- **Optional override:** the `TEST_KEYSTORE_B64` Actions secret, if set,
  replaces the committed file. It must hold this same key
  (`base64 -w0 android/test-signing/dreamloom-test-public.jks`), or test
  builds stop installing over each other.

### Updating a test build and keeping progress
- **Phone already has 1.2.1 or older:** uninstall it once before installing
  1.3. Those builds used a per-run key, so Android refuses 1.3 as an update.
  That one uninstall loses the old progress, unless cloud save is on.
- **From 1.3 on:** download the new APK and install it over the old one.
  Android keeps the app's data, and the save loads in the new version.
- **What makes that work:**
  - Every test build is signed with the same fixed test key.
  - versionCode always goes up: major×10000 + minor×100 + patch, from the
    build number you type, so 1.3 is 10300 and 1.3.1 is 10301. Never reuse
    or lower a number.
  - The save file carries `schemaVersion`. Every format change adds a step
    to `saveMigrations` in `lib/services/save_service.dart`, so any older
    save loads in any newer version. Tests keep a save fixture for every format
    version (`test/fixtures/saves/`) and load each one in the current build.
- **Going back to an older version is not supported.** Android refuses to
  install a lower versionCode over a newer one; uninstalling first wipes the
  progress. If an older build ever reads a newer save (via cloud save, say),
  it ignores fields it doesn't know.
- **Store builds** are signed with the Play key, so a test build and the
  Play Store version can't update each other. That is expected: testers
  uninstall the test build once when moving to the store version.
