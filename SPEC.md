<!-- Exported from the 'Idle game plan' Claude Doc on 2026-12-21. -->

# Idle game plan
 · 

## The plan in brief
Build **Dreamloom**, an idle game where you spin dreams for a sleeping town, in Flutter for Android, and launch on Google Play after a 14-day closed test. The mechanics stay standard (upgrades, managers, offline earnings, prestige); the theme is what makes it new.
This doc is also the build spec. Claude Code follows it section by section to build, test and package the game, and you do the few store steps only you can do.
- **Money:** opt-in rewarded ads first, a few simple purchases (remove ads, starter pack), no banners.
- **Growth:** launch free with invite-a-friend rewards, promote it yourself, and only turn on paid ads once one player’s earnings over 30 days are higher than the cost of one paid install.
- **Assumptions:** you build it alone, part-time, with some coding but little game-dev experience, a small budget, and English as the game’s language. The open questions at the end could change this.

## Decisions
You handed every decision to Claude on 21 December 2026, so these choices are final and the whole spec is written for them.
 | Decision
 | Final choice
 | Main alternative

 | Theme
 | Night Shift, a dream workshop
 | Cloud Shepherd, Lost & Found Bureau, Mycelium

 | Final name
 | Dreamloom (the Night Shift concept). A quick web search on 21 December 2026 found no game with this name
 | Dreamloom, Lantern Town

 | Engine
 | Flutter (Dart). All code and config is text, it builds and tests from the command line, Google publishes the ads plugin and the Flutter team the purchases plugin, and iPhone can come later from the same code
 | Unity: stronger for heavy animation, but most work happens in its editor, which Claude Code can’t drive well

 | Screen
 | Portrait, one-handed, phones first
 | Landscape

 | Language
 | English at launch
 | Hindi in a later update

 | Audience
 | Ages 13 and up, not aimed at children, so the Families ad rules don’t apply
 | Under 13 brings strict ad limits

 | Art
 | Drawn in code (shapes, gradients, glow) plus simple vector icons, so no artist is needed
 | Paid illustrator for icons and backgrounds

 | Analytics and crash reports
 | Firebase Analytics and Crashlytics (free)
 | None at launch

 | Website for privacy policy and app-ads.txt
 | A free GitHub Pages site
 | Any personal domain

 | Package name
 | com.dreamloom.idle. It can never change after publishing
 | —

## Concept options
Night Shift is the pick, because its theme explains the idle mechanic itself: the town dreams while you are away, so offline earnings feel like part of the story. All four are original ideas; a quick search found no well-known mobile idle game on any of them.
 | Concept
 | What you do
 | What a quick search found
 | Art effort

 | **Night Shift** (pick)
 | Run the dream workshop of a sleeping town: spin dream threads, weave dreams, chase off nightmares, light up more windows
 | One small idle game sets a factory in a dream world ([My Dream Factory](https://appgoblin.info/apps/com.crearthor.dreamfactory), about 216 installs by AppGoblin’s estimate); a different loop
 | Low: night palette, glowing shapes

 | **Cloud Shepherd**
 | Grow and herd clouds, sell rain to dry villages, ride out monsoon events
 | Only small itch.io experiments, such as [Idle Rain](https://brandersonstudio.itch.io/idlerain)
 | Low to medium

 | **Lost & Found Bureau**
 | Run a city’s lost property office: sort what comes in, return it, collect rare finds in an album
 | Lost-and-found exists as hidden-object games ([example](https://apps.apple.com/us/app/-/id6751222209)), not as idle
 | Medium: many item icons

 | **Mycelium**
 | Grow a fungus network under a forest, trade nutrients with trees
 | Several PC fungus sims ([Fungal Colony Sim 2](https://store.epicgames.com/p/fungal-colony-sim-2-526b9e)), little on mobile
 | Low

A mail or carrier-pigeon theme was dropped: [Idle Mail Tycoon](https://apps.apple.com/us/app/id1562670118) and [Idle Courier](https://apps.apple.com/gb/app/idle-courier/id1521837534) already cover delivery. The searches were quick, so do one more Play Store search for your final name before you commit to it.

## Core loop and progression
The player earns dreamlight from sleeping houses, spends it on dream looms, automates them, and every so often ends the night to come back stronger. Sessions should last 2 to 5 minutes, a few times a day.
- **Earn:** each lit window in the town sends dreamlight to the workshop.
- **Build:** buy dream looms, one per dream type (flying, food, ocean, old friends, space and so on), 6 to 8 in all. Later looms cost more and pay more.
- **Level up:** each level adds output. At levels 25, 50, 100 and 200 a loom’s speed or output doubles, which gives the satisfying jumps.
- **Automate:** hire a helper for each loom so it runs without tapping.
- **Expand:** light up the next street, then the next neighbourhood.
- **Prestige (Dawn):** when progress slows, end the night. Looms reset, and you earn moonstones that raise all earnings for good. Every few dawns a new town opens (village, harbour city, floating islands).
- **Offline earnings:** the town keeps dreaming while the player is away, for a full day (24 hours, since 1.8). On return, a screen shows what they earned, with an option to double it by watching an ad.
- **Nightmares:** a nightmare drifts in every few minutes. Tapping it away gives a burst of dreamlight; ignoring it costs nothing, so it never feels like a punishment.
- **Numbers:** each level costs about 7% to 15% more than the last. Store values as doubles and show them as K, M, B, then aa, ab. Balance the curves in a spreadsheet before coding them.
- **First-day targets:** three looms within 10 minutes, first helper within 20, first Dawn after about 1 to 2 hours of play.

## Content and balance
The launch version has one town with 8 looms, helpers, upgrades, Dawn prestige, boosts and daily rewards. These are starting values; the balance tests and playtests will tune them, so keep every number in one config file.

### Currencies
- **Dreamlight:** main soft currency, earned by looms, spent on looms, helpers and upgrades. Resets at Dawn.
- **Moonstones:** prestige currency, earned at Dawn. Each one adds 2% to all output, forever.
- **Stars:** premium currency. Earned slowly (daily chest, achievements, ads) and sold in packs. Spent on time warps and boosts.

### Looms
 | #
 | Loom
 | Base cost
 | Output per cycle
 | Cycle (s)
 | Cost growth
 | Helper cost

 | 1
 | Flying dreams
 | 5
 | 1
 | 1
 | 1.07
 | 1,000

 | 2
 | Sweet dreams
 | 75
 | 50
 | 3
 | 1.15
 | 15,000

 | 3
 | Ocean dreams
 | 900
 | 450
 | 6
 | 1.14
 | 180,000

 | 4
 | Old-friend dreams
 | 11,000
 | 3,800
 | 12
 | 1.13
 | 2.2M

 | 5
 | Adventure dreams
 | 130,000
 | 45,000
 | 25
 | 1.12
 | 26M

 | 6
 | Music dreams
 | 1.6M
 | 520,000
 | 60
 | 1.11
 | 320M

 | 7
 | Space dreams
 | 19M
 | 6.2M
 | 180
 | 1.10
 | 3.8B

 | 8
 | Time-travel dreams
 | 230M
 | 75M
 | 600
 | 1.09
 | 46B

Helper cost is 200 times the loom’s base cost. A loom without a helper runs one cycle per tap; with a helper it runs on its own.

### Formulas
Cost of the next level, where n is levels owned, b the base cost and g the growth:

$$ \text{cost}(n) = b \cdot g^{n} $$
Cost of buying k levels at once (the x10, x100 and Max buttons):

$$ \text{cost}(n, k) = b \cdot g^{n} \cdot \frac{g^{k} - 1}{g - 1} $$
Most levels affordable with cash c:

$$ k_{\max} = \left\lfloor \log_{g}\!\left( \frac{c\,(g - 1)}{b \cdot g^{n}} + 1 \right) \right\rfloor $$
Income per second of one loom, where o is base output, L the level, t the cycle time, M the milestone multiplier, U its upgrade multiplier, S the moonstone count and B the boost (2 while a boost runs, else 1):

$$ \text{rate} = \frac{o \cdot L \cdot M \cdot U \cdot (1 + 0.02\,S) \cdot B}{t} $$
- **Milestones:** at levels 25, 50, 100, 200, 300 and 400, the loom’s cycle time halves (down to a floor of 0.25 s); after that floor, each milestone doubles output instead.
- **Upgrades:** three per loom, each x3 output, costing 2,500, 250,000 and 25,000,000 times the loom’s base cost. Two global upgrades give x3 to all looms, unlocked when all 8 looms reach level 100 and 200.
- **Offline cap:** 24 hours for everyone since 1.8. The four old upgrades (+2 hours each) are no longer sold; bought ones still count.

### Dawn (prestige)
Total moonstones depend on all dreamlight earned since install (E):

$$ S_{\text{total}} = \left\lfloor \sqrt{E / 10^{9}} \right\rfloor $$
The Dawn button shows the moonstones a reset would add (total minus already owned) and lights up at 10 or more. Target: first Dawn after 1 to 2 hours of play, and each later Dawn reached faster than the last.

### Boosts, events and rewards
- **Boost:** 2x all earnings for 4 hours, offline included, from a rewarded ad or 30 stars. Stacks up to 12 hours.
- **Time warp:** instantly earn 1 hour of income for 20 stars, or 4 hours for 60.
- **Nightmares:** one appears every 90 to 180 seconds while the app is open. Tapping it gives 30 seconds of income; it fades after 20 seconds if ignored.
- **Daily chest:** a 7-day streak, giving 5, 5, 10, 10, 15, 15 and 40 stars. Missing a day restarts it at day 1.
- **Achievements:** about 30 (own 100 levels of a loom, first Dawn, and so on), each worth 5 to 20 stars.
- **Free stars from ads:** 3 stars per ad, up to 5 times a day.

### Number display
Store every amount as a double. Show values under 1,000 as they are, then K, M, B, T, then two-letter suffixes aa, ab … zz, with three significant digits (12.3M). Cap at about 10^300 and treat anything higher as the cap.

## Screens and UI flow
The game is one main screen with five tabs, plus a few pop-ups. Everything is reachable with one thumb in portrait.

### Launch flow
- **Loading:** load the save, start the ads SDK, read the clock.
- **Consent form:** only for players in the EEA, UK and Switzerland, shown by Google’s consent tool on first launch.
- **Welcome back:** if the player was away over 1 minute, show what the town earned, with Collect and Collect x2 (rewarded ad).
- **Daily chest:** if a new day’s reward is ready.
- **Town tab.**

### Main screen
- **Top bar:** dreamlight total, income per second, stars, boost timer, achievements button, settings gear.
- **Town scene:** a night skyline that fills the top third. Each loom bought lights more windows, and dream wisps float from roofs to the workshop. Nightmares drift in here.
- **Bottom nav:** Town, Upgrades, Helpers, Dawn, Shop.

### Tabs
 | Tab
 | What it shows

 | Town
 | Buy-amount toggle (x1, x10, x100, Max) and 8 loom cards. Each card: icon, name, level, progress bar to the next milestone, income, a cycle bar, and a Buy button with the cost. Locked looms show their unlock cost greyed out

 | Upgrades
 | Affordable upgrades first, then locked ones, each with its effect and cost

 | Helpers
 | One helper per loom, with portrait, name and cost

 | Dawn
 | Moonstones owned, moonstones a Dawn would add, the new bonus, and a Dawn button with a confirm dialog

 | Shop
 | Purchases, then star spending (boost, time warps), then free stars by ad, and a Restore purchases button

### Pop-ups and other screens
- **Settings:** sound, music, haptics, number format, privacy choices (re-opens the consent form, required where consent applies), privacy policy link, credits, version number, enter an invite code (first 7 days only), delete save (with a typed confirm).
- **Achievements:** list with progress and Claim buttons. Friends, opened from the top bar: your invite code, a Share button, friends who joined and the reward ladder.
- **Purchase result:** success or failure message; never a silent fail.
- **No-ad fallback:** “No ad available right now, try again soon” when an ad fails to load.

### First five minutes (tutorial)
A soft pointer guides one step at a time, and can be skipped:
- Tap the first loom to spin a dream.
- Buy a second level.
- Buy the second loom.
- Hire the first helper and watch it run on its own.
- Open Upgrades and buy one.
After that, hints appear only when something new unlocks (first upgrade, Dawn, Shop).

## Art, sound and assets
The look is a calm night town in soft glowing colours, built almost entirely from shapes drawn in code, so Claude Code can make it without an artist. If you later want hand-drawn art, only the icons and backgrounds change.

### Style guide
- **Palette:** night sky #14123A to #2B2560, moon gold #F6C75A, window glow #FFE7A3, text #F4F1FF, and one pastel per loom (sky blue, pink, teal, peach, green, lilac, violet, amber).
- **Shapes:** rounded corners everywhere (12 to 20 px), soft outer glow on anything you can tap, no hard black outlines.
- **Motion:** slow and gentle. Stars twinkle, wisps drift, buttons pop slightly on tap, big numbers count up over 0.3 s.
- **Font:** Baloo 2 from Google Fonts (SIL Open Font License, free to ship). It also covers Hindi letters for a later update.

### Asset list
 | Asset
 | Format and size
 | How it’s made

 | Town skyline, moon, stars, windows
 | Drawn at runtime
 | Flutter painter code, so it scales to every screen

 | Dream wisps and sparkles
 | Drawn at runtime
 | Simple particle code

 | 8 loom icons (wing, cupcake, wave, two friends, compass, music note, planet, hourglass)
 | SVG, 96 px base
 | Hand-written vector paths by Claude Code

 | 8 helper portraits
 | SVG
 | A sleepy figure in a nightcap, one colour per loom

 | Currency icons (dreamlight, moonstone, star)
 | SVG
 | Vector paths

 | Nightmare sprite
 | SVG plus a wobble animation
 | Vector paths

 | App launcher icon
 | Adaptive icon: foreground and background layers
 | Moon over a glowing window, exported to every density

 | Play Store icon
 | PNG 512 x 512, under 1 MB
 | Same art, exported

 | Feature graphic
 | PNG or JPEG 1024 x 500, no transparency
 | Town scene with the game name

 | Store screenshots
 | 4 to 8 portrait at 1080 x 1920
 | Captured automatically by a test script from the real game

 | Sound effects (tap, buy, milestone, helper, Dawn, purchase)
 | OGG, under 50 KB each
 | Free CC0 packs such as Kenney’s UI sounds

 | Music
 | One calm loop, OGG
 | Launch without music by default; add a licensed or CC0 track later

Every third-party file (font, sounds) gets a line in a CREDITS file with its licence, and the Credits screen shows it.

## Ads and purchases
Earn mainly from rewarded ads the player chooses to watch, and sell a few clear purchases. Ads should feel like a gift, never a toll, because players who feel pushed leave and stop earning you anything.

### Ad placements
 | Placement
 | Format
 | Reward
 | Limit

 | Welcome back
 | Rewarded
 | Double the offline earnings
 | Once per return

 | Boost
 | Rewarded
 | 2x all earnings for 4 hours, stacks to 12
 | No limit beyond the cap

 | Free stars
 | Rewarded
 | 3 stars
 | 5 per day

 | Nightmare bonus
 | Rewarded, offered every 5th nightmare
 | 10 minutes of income
 | 3 per day

- **Interstitials:** off at launch. Test them in a later update, at most one every 5 minutes, only after closing a screen, never in the first two days.
- **Banners and app-open ads:** none.
- **Ad not ready:** the button shows a short wait message; the game never blocks on an ad.

### Purchases
Prices are defaults in rupees; Play Console converts them for other countries, and you can adjust each one.
 | Product ID
 | Type
 | Price
 | What the player gets

 | remove_ads
 | One-time
 | ₹299
 | Rewards from ad buttons arrive instantly with no ad, and no interstitials ever

 | starter_pack
 | One-time, offered for 72 hours after the tutorial
 | ₹99
 | 150 stars and a 12-hour boost

 | golden_loom
 | One-time
 | ₹399
 | Permanent 2x income that survives every Dawn

 | stars_80
 | Consumable
 | ₹79
 | 80 stars

 | stars_300
 | Consumable, marked best value
 | ₹249
 | 300 stars

 | stars_1100
 | Consumable
 | ₹799
 | 1,100 stars

 | stars_3000
 | Consumable
 | ₹1,999
 | 3,000 stars

No loot boxes or random paid rewards, and every price shows before purchase.

### Google’s share
For players outside the first-wave markets (India included), Play currently takes 15% of purchase revenue on your first US$1M a year once you enrol in the 15% tier, so enrol as soon as the account is set up ([Play service fees](https://support.google.com/googleplay/android-developer/answer/112622?hl=en)). New fee rules reach the rest of the world on 30 September 2027, with 10% for developers earning under $1M ([fee changes](https://support.google.com/googleplay/android-developer/answer/16954621?hl=en-en)).

### Rules for reinvesting ad money
- **Measure first:** for the first 4 to 6 weeks after launch, spend nothing on paid ads. Track 1-day, 7-day and 30-day retention, and average earnings per player over 30 days (ads plus purchases).
- **Test small:** run one small Google App campaign in one country, then compare 30-day earnings per player with the cost per install.
- **Scale only if it pays:** keep spending while 30-day earnings per player are at least 1.3 times the cost per install. Pause when they drop below 1.
- **Keep 5%:** move 5% of every payout aside before reinvesting, as you planned.
- **Plan for the timing gap:** ad networks charge you now, while ad and Play earnings arrive in monthly payouts, so start with a budget you can wait a month or two to recover.

## Invite a friend
Every player gets an invite code, and both players earn big in-game rewards once the friend reaches their first Dawn. Rewards wait for that first Dawn, not the install, so the game rewards real players rather than empty installs, which Google filters from its charts and advises against ([Google on incentivized installs](https://android-developers.googleblog.com/2017/06/google-plays-policy-on-incentivized.html?hl=en)).

### How it works for players
- **Share:** the Friends screen shows the player’s code (for example DREAM-7K2Q) and a Share button that opens the phone’s share sheet with a short message and a Play Store link carrying the code.
- **Join:** when a friend installs from that link, the game reads the code from Play on first launch and attaches it automatically. Without the link, the friend can type the code in Settings during their first 7 days.
- **Unlock:** the friend sees “Reach your first Dawn to unlock your gift”. When they do, both players get their rewards the next time they’re online.

### Rewards
The new player gets 100 stars and a 12-hour boost at their first Dawn. The inviter gets 100 stars for every friend who reaches their first Dawn, plus a ladder of bonuses:
 | Friends joined
 | Inviter’s bonus

 | 1
 | Golden nightcaps for all helpers (look only)

 | 3
 | Permanent +25% income, kept through every Dawn

 | 5
 | 500 stars and a 24-hour boost

 | 10
 | Aurora sky theme and another permanent +50% income

 | 25
 | Dream Ambassador title and 2,000 stars

After 25 friends, each new one gives 50 stars, up to 50 friends in all. Rewards are game items only: never cash, gift cards or anything with money value, and never for ratings, reviews or ad clicks.

### Rules against abuse
- One code per player, and a player can enter only one code, once, within 7 days of install.
- A player can’t use their own code, and a reinstall on the same account doesn’t count as a new friend.
- At most 10 friends can qualify for one inviter per day; anything above waits for the next day.
- The server accepts requests only from the real app on a real phone, checked with Firebase App Check and Play Integrity.
- First Dawn is reported by the phone, so a determined cheater could still fake it. The checks above keep that rare, and the rewards are only in-game.

### Technical design
- **Player ID:** Firebase anonymous sign-in on first launch. No name or email is asked for.
- **Install link:** the Play Store link carries the code in its referrer field, read on first launch through Google’s [Play Install Referrer](https://developer.android.com/google/play/installreferrer) library via a small Kotlin bridge, so no third-party package is needed.
- **Server:** Firebase Cloud Functions with Firestore, in TypeScript, in a functions/ folder. Five callable functions: createCode, applyCode, reportFirstDawn, listRewards, claimReward. Firestore rules block all direct writes from the app.
- **Data:** players/{id} (code, install time, invited by, first Dawn time), codes/{code} (owner), referrals/{friendId} (inviter, pending or qualified, time).
- **Offline:** the game stays fully playable offline; invite actions queue and retry when the phone is back online.
- **Cost:** Cloud Functions need Firebase’s pay-as-you-go Blaze plan, which includes a free monthly allowance of about 2 million calls ([Firebase FAQ](https://firebase.google.com/docs/functions/faq-and-troubleshooting?hl=en)). That should cover the early months; set a budget alert of a few hundred rupees.
- **Packages added:** firebase_auth, cloud_functions, firebase_app_check.
- **Analytics events:** invite_screen_open, invite_shared, invite_code_applied (source: link or typed), invite_qualified, invite_reward_claimed (tier).

### Tests
- Server tests run against the Firebase emulators: code creation is unique, self-invite and double entry are refused, the 7-day window and daily cap hold, rewards are granted once.
- App tests with a fake server: the link code is applied automatically, a typed code works, rewards appear after first Dawn, everything works offline.
- Manual check: install from a real invite link through the closed test track and confirm both players get rewards.

## Tech stack and code structure
The game is a Flutter app with a pure-Dart game engine at its centre, so every rule can be unit-tested without a phone. Ads, purchases, saving and analytics sit behind small interfaces, each with a fake version for tests.

### Stack
 | Part
 | Choice

 | Language and framework
 | Dart on the current stable Flutter release

 | State
 | flutter_riverpod

 | Graphics
 | Flutter widgets, CustomPainter for the town, flutter_svg for icons (no game engine needed)

 | Ads and consent
 | google_mobile_ads, published by Google, which also carries the consent tool ([package](https://pub.dev/packages/google_mobile_ads), [consent guide](https://developers.google.com/admob/flutter/privacy/gdpr))

 | Purchases
 | in_app_purchase, published by the Flutter team, with consumable and one-time products ([package](https://pub.dev/packages/in_app_purchase))

 | Analytics and crashes
 | firebase_core, firebase_analytics, firebase_crashlytics

 | Sound
 | audioplayers

 | Saving
 | JSON file in the app’s documents folder via path_provider

 | Tests
 | flutter_test, integration_test, mocktail

 | Code checks
 | flutter_lints, plus dart format and flutter analyze with zero warnings

Invite rewards add firebase_auth, cloud_functions and firebase_app_check, and a small Firebase server described in Invite a friend.

### Android settings
- **targetSdk 36** (Android 16), required for new apps and updates from 31 August 2026 ([target API rules](https://developer.android.com/google/play/requirements/target-sdk?hl=en)).
- **minSdk 24**, which covers nearly all phones still in use and meets the plugins’ minimums.
- **Play Billing Library 7 or newer** inside the purchases plugin; Play has required version 7 since 31 August 2026 ([billing deprecation FAQ](https://developer.android.com/google/play/billing/deprecation-faq?hl=en)). Check the plugin’s version at build time.
- **Release format:** Android App Bundle (.aab) with code shrinking on.

### Folders

```
lib/
  main.dart              start-up: Firebase, consent, ads, load save
  app/                   app widget, theme, navigation
  config/balance.dart    every number from the balance section, nothing hard-coded elsewhere
  core/                  number formatting, Clock interface, random source
  game/
    model/               GameState, LoomState, HelperState, UpgradeState (immutable, JSON-serialisable)
    engine/              pure Dart: tick, buy, hire, upgrade, dawn, offline, nightmares, daily chest
  services/              save, ads, billing, analytics, audio, consent, invites: interface + real + fake each
  ui/
    screens/             town, upgrades, helpers, dawn, shop, friends, settings, achievements
    widgets/             loom card, top bar, buttons, dialogs
    painters/            skyline, stars, wisps
android/                 includes a small Kotlin bridge for the Play Install Referrer library
functions/               Firebase Cloud Functions (TypeScript) for invites, with emulator tests
firestore.rules          blocks direct writes from the app
assets/                  svg/, audio/, fonts/
test/                    unit and widget tests
integration_test/        full play-through, purchase and ad flows with fakes, screenshot capture
tool/                    balance simulator, icon export
store/                   listing texts, privacy policy, app-ads.txt, Play Console form answers
```

### Game loop
- A ticker advances the engine 10 times a second with the real elapsed time; the engine never reads the clock itself, which makes it testable.
- When a loom’s cycle is shorter than 0.25 s, its bar stays full and the card shows income per second instead of flickering.
- Autosave every 30 seconds, after any purchase, and when the app goes to the background.

## Saving, offline time and cheating
A player must never lose progress or a paid item, so saving is the most carefully tested part of the game. Cheat protection stays light, because this is a single-player game and only paid items need real protection.

### Saving
- **One JSON file** holding the full GameState plus a schemaVersion number. Each new version adds a migration function, with a test that loads every older format.
- **Safe writes:** write to a temporary file, then rename it over the old one, and keep the previous good save as a backup. If the main file is unreadable, load the backup and log it to Crashlytics.
- **Reinstall:** turn on Android Auto Backup for the save file so it comes back after a reinstall on the same Google account. Cloud save across devices comes in a later update.
- **Saved timestamps:** last-seen time, boost end time, daily chest day, starter pack deadline.

### Offline earnings
- On launch or return, away time = now minus last-seen time.
- If away time is negative (the clock was moved back), treat it as zero and reset last-seen to now.
- Cap it at the player’s offline cap (2 to 10 hours).
- Only looms with helpers earn, at their full rate; boost time counts only while it was running.
- Show the result on the Welcome back screen.

### Cheating
- **Clock changes:** forward jumps still hit the offline cap, and backward jumps give nothing, which limits what a changed clock can gain. Accept that; it only affects the cheater’s own game.
- **Paid items:** granted only after Play confirms the purchase. Each purchase is acknowledged or consumed straight away, because Play refunds purchases that aren’t acknowledged within three days. Purchase tokens are saved so a consumable is never granted twice.
- **Restore:** on every launch, the game asks Play for owned one-time products and re-grants any that are missing, so a reinstall never loses remove_ads or golden_loom.

## Ads, billing and analytics integration
All three services are built and tested with Google’s test IDs and fakes first; real IDs go in only for the release build. Live ads should never be tapped by you or your testers, because AdMob treats that as invalid traffic.

### Ads (AdMob)
- **IDs:** the AdMob app ID goes in the Android manifest; ad unit IDs come in through build settings (--dart-define), with Google’s public test IDs as the default so a debug build can never show live ads.
- **Consent first:** on every launch, update consent information, show the consent form if it’s required, and only then start the ads SDK and load ads. Settings shows a Privacy choices button whenever consent applies.
- **Rewarded flow:** keep one rewarded ad loaded at all times and load the next one as soon as one is shown. Grant the reward only in the earned-reward callback, never on close.
- **Failures:** if an ad isn’t ready within 5 seconds, show the no-ad message; never freeze the game waiting.
- **Going live:** ads serve fully only once the app is published on Play, linked in AdMob, and your AdMob account is verified with payment details. A new app may see limited ad serving during a review that usually takes 2 to 3 days ([AdMob app readiness](https://support.google.com/admob/answer/10564477?hl=en)).
- **app-ads.txt:** publish it on the developer website named in your Play listing, so AdMob can confirm you own the app ([app-ads.txt](https://support.google.com/admob/answer/9363762?hl=en)).

### Purchases (Play Billing)
- **Products:** create the seven product IDs from the purchases table in Play Console once a build with billing is uploaded and your payments profile is set up.
- **Flow:** load products at start-up, show Play’s own price strings, start the purchase, then handle every state: purchased (grant, then acknowledge or consume), pending (show “waiting for payment”, since UPI and some other methods can take time, and grant when it completes), error and cancelled (show a message).
- **Restore:** re-grant owned one-time products on every launch and from the Restore button.
- **Testing:** add yourself and testers as licence testers in Play Console so test purchases are never charged.
- **No server at launch:** purchases are checked on the phone only. A small verification server is a later update if fraud shows up.

### Analytics events
 | Event
 | Parameters

 | tutorial_step
 | step (1 to 5), skipped

 | loom_buy
 | loom_id, new_level, amount

 | helper_hire
 | loom_id

 | upgrade_buy
 | upgrade_id

 | dawn
 | moonstones_gained, dawn_count, minutes_since_last

 | ad_offer_shown, ad_reward_earned, ad_failed
 | placement

 | purchase_start, purchase_done, purchase_failed
 | product_id, reason

 | offline_collect
 | hours_away, doubled

 | daily_chest_claim
 | streak_day

User properties: dawn_count, is_payer, has_remove_ads. No names, emails or other personal details are collected. Crashlytics also logs save failures and purchase errors as non-fatal reports.

## Testing
Every change must pass format, analyze and the full test suite before it counts as done, and the balance simulator must hit its targets. Real-phone checks and the 14-day closed test catch what automated tests can’t.

### Automated tests
 | Area
 | What the tests prove

 | Engine math
 | Level cost, bulk cost and Max match the formulas; milestones change cycle time or output at exactly 25, 50, 100, 200, 300, 400; income per second is right with every multiplier combined

 | Dawn
 | Moonstone count matches the formula; Dawn resets looms, helpers and upgrades but keeps moonstones, stars, golden_loom and remove_ads

 | Offline
 | Correct earnings for 0 s, 59 s, 2 h and 30 h away; a negative clock change gives nothing; only automated looms earn; boost counts only while active

 | Boost, chest, starter pack
 | Stacking stops at 12 h; the streak restarts after a missed day; the starter pack disappears after 72 h

 | Number format
 | 999, 1.00K, 12.3M, 1.00aa and the cap all display correctly

 | Save
 | Round trip with no loss; a corrupt file falls back to the backup; every old schema version migrates

 | Ads (fake)
 | Reward is given only on the earned callback; a failed load shows the message; remove_ads skips the ad and still grants

 | Billing (fake)
 | Purchased, pending then purchased, cancelled, error, and restore all end in the right state; no double grant from a repeated token

 | Widgets
 | Loom card, top bar, shop and dialogs render at 360, 411 and 600 dp widths and at 1.5x font size without overflow

 | Integration
 | A scripted player goes from a new install through the tutorial, eight looms and one Dawn, using the fake clock

 | Screenshots
 | The same script saves 1080 x 1920 store screenshots

Target coverage: 90% or more of lib/game/. A GitHub Actions workflow runs format, analyze, tests and a release bundle build on every push.

### Balance simulator
tool/simulate.dart plays the game with a simple greedy strategy and fails if any target is missed:
- 3 looms within 10 minutes, first helper within 20.
- First Dawn reachable between 60 and 120 minutes.
- Never more than 15 minutes without something affordable to buy.
- Each of the first five Dawns comes sooner than the one before.

### Manual checklist on real phones
- A low-memory phone (2 to 3 GB) runs smoothly for 30 minutes without heating up
- Android 7, 10, 14 and 16 (borrow phones or use emulators)
- Small (360 dp) and large screens, and the largest system font size
- Airplane mode: game works, ad buttons show the no-ad message
- Kill the app mid-purchase, reopen, purchase is granted once
- Pending payment completes later and is granted
- Change the phone’s clock forward and back
- Uninstall and reinstall: progress and paid items return
- Consent form appears when the consent tool’s debug setting pretends to be in the EEA, and Privacy choices reopens it
- Sounds respect the mute settings and the phone’s silent mode
- Play Console’s pre-launch report shows no crashes or accessibility errors

### Closed test
Personal developer accounts created after 13 November 2023 need a closed test with at least 12 testers opted in for 14 days in a row before production access ([testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)). Use those two weeks as a real playtest: give testers a short feedback form and fix what they find before applying.

## Build, signing and release
The release path is internal test, then a 14-day closed test, then production in stages. Claude Code prepares the signed bundle and the listing text; the Play Console steps are yours.

### Signing
- You create an upload key on your own computer (one keytool command, which Claude Code can give you) and store it, with its passwords, somewhere safe and backed up.
- The build reads the key’s location and passwords from a key.properties file that is never committed to git.
- Turn on Play App Signing when you create the app, so Google holds the final signing key and a lost upload key can be reset.
- Every release raises versionCode by one; versionName follows 1.0.0, 1.0.1, 1.1.0.

### Play Console steps, in order
- **Developer account:** one-time US$25 fee, a valid government ID and a card in your legal name, and verifying an Android device with the Play Console app ([account setup](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en)).
- **Payments profile:** needed before you can sell purchases; then enrol in the 15% service fee tier.
- **Create the app:** name, default language, “Game”, “Free”.
- **App content forms:** privacy policy link, ads (yes), app access (no login needed), content rating questionnaire, target audience (13 and up), data safety (analytics, crash logs, advertising ID and an anonymous player ID collected, none shared for sale), advertising ID use.
- **Internal test:** upload the first .aab, add yourself, check install, ads with test IDs and licence-tester purchases.
- **Products:** create the seven purchase products.
- **Closed test:** at least 12 testers opted in for 14 days in a row.
- **Apply for production** from the Dashboard, answering Google’s questions about the test.
- **AdMob:** add the app, link it to the Play listing, swap in the real ad unit IDs, publish app-ads.txt.
- **Production:** roll out to 20% of users, watch crashes and reviews for 2 to 3 days, then go to 100%.

## Store listing
The listing is drafted by Claude Code as files in the repo (store/), so you only paste and upload. The first screenshot and the short description do most of the selling.
 | Item
 | Requirement
 | Plan

 | Title
 | Short and searchable
 | Final name plus “Idle”, for example “Dreamloom: Idle Dream Town”

 | Short description
 | Up to 80 characters
 | “Spin dreams for a sleeping town. It keeps dreaming even while you’re away.”

 | Full description
 | Plain text
 | 3 short paragraphs and a feature list, written in store/description.txt

 | App icon
 | 512 x 512 PNG, under 1 MB
 | From the launcher icon art

 | Feature graphic
 | 1024 x 500, no transparency
 | Town scene and name

 | Screenshots
 | At least 2 to publish, up to 8; Google suggests 3 or more portrait 1080 x 1920 for games
 | 6 captured by the test script, each with a one-line caption

 | Preview video
 | Optional, a YouTube link
 | Later update

 | Category
 | —
 | Games, Simulation

 | Contact email and website
 | Website needed for app-ads.txt
 | GitHub Pages site with privacy policy and app-ads.txt

Graphic sizes are from Google’s [store listing asset guide](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en-GB). A privacy policy page is drafted in store/privacy.md, describing the analytics, crash and advertising data the game collects.

## Steps only you can do
These 10 steps are all that needs you, about 3 to 4 hours of your time in total plus the 14-day tester wait. Claude Code does everything else and writes every ID, value and form answer you need into store/, so you mostly copy and paste. Each step needs your identity, your money or your agreement to Google’s terms, which is why Claude Code can’t do it.

### Before the build starts (week 1, about 1.5 hours)
- Confirm the decisions table and pick the final name.
- Install Claude Code on a computer (Windows, Mac or Linux) and let it install Flutter and the Android tools; accept the Android SDK licence when it asks.
- Sign in once in the terminal to GitHub (gh auth login) and Firebase (firebase login). Claude Code then creates the code repository, the Firebase project, the website and the invite server for you.
- In the Firebase console, switch the project to the Blaze plan with your card and set a budget alert.
- Open a Play Console developer account: US$25, ID check, and verify your phone with the Play Console app. Start early, because the ID check can take a few days.
- Open an AdMob account, add payment details, add the app as not yet published, create four rewarded ad units, and paste their IDs into the file Claude Code gives you.

### When the build is ready (about week 10, about 1.5 hours)
- When Claude Code creates the upload key, choose its password yourself and back up the key file and password somewhere safe.
- In Play Console: set up the payments profile and enrol in the 15% fee tier, create the app, paste the form answers from store/, upload the bundle, create the 7 products from the list, and copy the app signing SHA-256 fingerprint into the file Claude Code asks for.
- Invite 12 or more testers to the closed test and keep them opted in for 14 days.

### At launch (about week 13)
- Apply for production, press publish, and link the live app in AdMob. Claude Code then switches the game to the real ad IDs for the next update.

## Milestones to launch
A first release is realistic about 13 weeks after you confirm the decisions, if you give it a few hours most days. The build weeks can shrink if Claude Code moves fast, but the 14-day closed test and Google’s reviews can’t.
Play the latest build at least once a week from week 3, because how the game feels can only be judged by playing it.

## Updates after launch
Ship small updates every 3 to 4 weeks, and let the numbers from analytics choose what comes next. Balance tweaks shouldn’t need an update at all: from v1.1, the balance numbers can also be changed remotely with Firebase Remote Config.
 | Version
 | When
 | What’s in it

 | 1.0.x
 | First 2 weeks
 | Fixes from crash reports and reviews only

 | 1.1
 | About a month after launch
 | Remote balance tuning; a notification when offline storage is full (asks permission first); interstitial test on a small share of players; Hindi

 | 1.2
 | Month 2
 | Second town, Harbour City, opened at the 3rd Dawn, with 8 new looms; a Full Moon weekend event with double earnings

 | 1.3
 | Month 3
 | Cloud save and achievements through Play Games; weekly leaderboard for dreamlight earned

 | 1.4
 | Month 4
 | Cosmetic town themes (lantern festival, snowy night) sold for stars or money; a preview video for the listing

 | 2.0
 | When Android earnings justify it
 | iPhone version from the same code. Needs a Mac and Apple’s yearly developer fee

If 1-day retention is under about 30% after launch, fix the first ten minutes before adding any new content.

## Handing this to Claude Code
Export this doc as Markdown, save it as SPEC.md at the root of a new repository, and ask Claude Code to build it one phase at a time. Each phase ends only when its done criteria pass, so problems surface early instead of at the end.

### Rules for the whole build
- Follow SPEC.md; if something in it is unclear or wrong, stop and ask rather than guess.
- Every number lives in lib/config/balance.dart; nothing is hard-coded elsewhere.
- Debug builds use Google’s test ad IDs only. Keys, passwords and real ad IDs never go into git.
- Use only the packages in the stack table unless you agree to another.
- After each phase: dart format, flutter analyze with zero issues, all tests passing, and a short note of what changed.

### Build phases
 | Phase
 | Builds
 | Done when

 | 1. Skeleton
 | Flutter project, package name, theme, fonts, CI workflow, number formatting
 | App launches to an empty themed screen; CI is green; format tests pass

 | 2. Engine
 | Models and pure-Dart engine for looms, helpers, upgrades, Dawn, boosts, nightmares, daily chest
 | All engine unit tests pass with 90% coverage; the balance simulator meets every target

 | 3. Screens
 | All tabs, pop-ups, tutorial, town painter, SVG icons, using fake services
 | Widget tests pass at three widths and large font; the scripted play-through finishes

 | 4. Saving
 | Save file, backup, migrations, offline earnings, Auto Backup rules
 | Save and offline tests pass; kill-and-reopen keeps progress

 | 5. Services
 | Consent, AdMob rewarded ads (test IDs), Play Billing, Firebase, invite system and its server
 | Fake-service tests pass; on an emulator, a test ad shows and rewards

 | 6. Polish
 | Sounds, haptics, animations, accessibility labels, credits, store texts, privacy policy, app-ads.txt, screenshot capture
 | Screenshots and store files exist; manual checklist items that can run on an emulator pass

 | 7. Release
 | Signing setup, release .aab, version numbers, release checklist
 | A signed .aab builds from a clean checkout with your key file in place

After phase 7, you take over with the Play Console steps, and Claude Code fixes whatever the internal and closed tests turn up.

### First prompt to give Claude Code

```
Read SPEC.md fully. Then build Phase 1 only, following the rules in "Handing this to Claude Code". When Phase 1's done criteria pass, stop and summarise what you built and what you need from me before Phase 2.
```

## Sources
Google’s pages checked on 21 December 2026:
- [Play app testing requirements for new personal accounts](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)
- [Target API level requirements](https://developer.android.com/google/play/requirements/target-sdk?hl=en)
- [Play Billing Library deprecation FAQ](https://developer.android.com/google/play/billing/deprecation-faq?hl=en)
- [Play service fees](https://support.google.com/googleplay/android-developer/answer/112622?hl=en) and [upcoming fee changes](https://support.google.com/googleplay/android-developer/answer/16954621?hl=en-en)
- [Play developer account registration](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en)
- [Store listing graphic assets](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en-GB)
- [AdMob app readiness](https://support.google.com/admob/answer/10564477?hl=en) and [app-ads.txt](https://support.google.com/admob/answer/9363762?hl=en)
- [AdMob consent for EEA users in Flutter](https://developers.google.com/admob/flutter/privacy/gdpr)
- [google_mobile_ads](https://pub.dev/packages/google_mobile_ads) and [in_app_purchase](https://pub.dev/packages/in_app_purchase) packages
