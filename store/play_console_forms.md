# Play Console form answers

Play Console > Policy and programmes > App content. Answers match what the
code actually does; if the code changes, update this file. Last checked
against pubspec.yaml and the manifest for 1.6.

## Privacy policy
`https://YOUR-GITHUB-NAME.github.io/privacy.html` (the page built from
`docs/privacy.html`).

## Ads
**Does your app contain ads?** Yes. Rewarded video ads (AdMob), shown only
when the player taps a button to watch one.

## App access
**All functionality is available without special access.** No login.

## Content rating (IARC questionnaire)
- Category: **Game**
- Violence: **No** (the "nightmares" are cute clouds that vanish when tapped; no harm is shown)
- Fear / horror: **No**
- Sexuality, nudity: **No**
- Language: **No**
- Controlled substances (drugs, alcohol, tobacco): **No**
- Gambling, simulated gambling: **No**. The daily chest has fixed, known rewards; nothing is staked or won back as money.
- Random items bought with money: **Yes, one**, if the form asks. The dream jar holds a known number of stars plus one helper card. The card is always Rare, but which helper it is for is random, each with the same chance. The odds are written on the jar in the Shop, before the purchase, as the Payments policy requires. Stars only buy boosts, time warps and research speed-ups, none of them random. Helper cards and companions are otherwise won by playing and are not sold.
- User-generated content or user interaction / chat: **Yes** (from 1.7: player and clan names, a clan room and a room for everyone; filtered, with report, block and mute; no private messages, pictures or voice)
- Shares user location: **No**
- Allows purchase of digital goods: **Yes**
- Unrestricted internet access (web browser): **No**

Expected rating: PEGI 3 / Everyone / IARC 3+, unless the random item above changes it: some boards add an "In-app purchases (includes random items)" notice or a higher age. Whatever the questionnaire returns is the answer.

## Target audience and content
- Target age groups: **13–15, 16–17, 18 and over** (not designed for children; ads are not set for families)
- Appeals to children? **No** (not designed for or directed at children under 13)
- Store presence: not in the "Teacher approved" programme

## News app
No.

## Health apps / Financial features / Government app
None.

## User-generated content (from 1.7)
Rules are accepted before the first typed message, name or clan. Report on
every message, player and clan; block on every player and message; an
automatic filter before anything is shown; three reports hide a message; a
daily review on `docs/review.html`; warning, 24 hours, 7 days, permanent.

## Advertising ID
**Does your app use advertising ID?** Yes.
Purposes: **Advertising or marketing** and **Analytics**.
(The manifest declares `com.google.android.gms.permission.AD_ID`.)

## Permissions
Internet, the advertising ID, vibration and notifications. None needs a
declaration form. Notifications are asked for only after the player says
yes in the game, are made by the phone itself (no push service, nothing is
sent), and can be turned off in Settings.

## Data safety

**Does your app collect or share any of the required user data types?** Yes.
**Is all of the user data collected by your app encrypted in transit?** Yes.
**Do you provide a way for users to request that their data is deleted?**
Yes: Settings > Friends and chat > Delete my account removes everything on
the server at once, and `delete.html` on the website says how to ask
without the game. Settings > Delete save removes the data on the phone.

| Data type | Collected | Shared | Optional? | Purposes |
|---|---|---|---|---|
| Device or other IDs (advertising ID, Firebase installation ID, and the random player ID behind invite codes) | Yes | Yes (with AdMob for ads) | Required | Advertising or marketing, Analytics, App functionality, Fraud prevention |
| App activity: app interactions | Yes | No | Required | Analytics |
| Personal info: user IDs (player ID) and name (a made-up player name others see) | Yes | No | Required | App functionality, Fraud prevention |
| Messages: other in-app messages (clan and open chat) | Yes | No | Optional | App functionality, Fraud prevention |
| App activity: other user-generated content (clan names and descriptions) | Yes | No | Optional | App functionality |
| Financial info: purchase history (what was bought in the game, from Google Play's receipt; no payment details) | Yes | No | Required | App functionality, Analytics |
| App info and performance: crash logs | Yes | No | Required | Analytics |
| App info and performance: diagnostics | Yes | No | Required | Analytics |
| Approximate location (from IP, by AdMob/Analytics) | Yes | Yes (AdMob) | Required | Advertising or marketing, Analytics |

Not collected: real name, email, phone number, contacts, photos, files, precise
location, health, payment details (Google Play handles payments;
the app never sees card details). The islands and festivals of 1.6 collect
nothing new.

Data is processed ephemerally? No. Data is sold? No.

## Government ID / account deletion
From 1.7 the game makes an anonymous account by itself (no user name or
password). Deletion link: `https://YOUR-GITHUB-NAME.github.io/delete.html`.

## Families / ads policy
The app is not in the Families programme and not directed at children.

## Store settings
- App category: Game > Simulation
- Contact details: support email (required), website (your GitHub Pages address)
