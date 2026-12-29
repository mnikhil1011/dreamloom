# Play Console form answers

Play Console > Policy and programmes > App content. Answers match what the
code actually does; if the code changes, update this file. Last checked
against the code, pubspec.yaml, the manifest and `functions/` for 2.0
(29 December 2026).

**One choice decides some answers:** whether the store build has friends,
clans and chat (`SOCIAL=true` in `config/release.env`; it is off unless you
turn it on). Rows marked **(social)** are only true with it on. Answer for
the build you upload, and update the forms before you switch it on.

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
- Gambling, simulated gambling: **No**, in our view. Nothing is staked, and nothing can be won back as money. If the form asks about prize wheels: the Lantern Wheel (Wednesdays) gives one free spin; more spins come from event tasks or an ad. Spins are not sold for money or gems, and the chance of every prize is shown.
- Random items bought with money: **Yes.** Three things can lead to a random helper card:
  - the **dream jar**: a known number of gems plus one rare card;
  - the **Night Pass** and **Midnight Pass** (and its upgrade): a known number of cards of known rarity;
  - an **extra minigame play for gems**: some prizes hold a card.
  In each case the rarity is known and which helper it is for is random. The Payments policy asks for the odds before the purchase. The dream jar and the passes show them. **The extra minigame play does not yet: fix that in the game before it goes on Play.** Companions are not sold.
- User-generated content or user interaction / chat: **Yes (social)**, else No (player and clan names, a clan room and a room for everyone; filtered, with report, block and mute; no private messages, pictures or voice)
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

## User-generated content (social)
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
yes in the game and can be turned off in Settings. The game's own reminders
are made by the phone itself. **(social)** Notifications about friends and
the clan go through Firebase Cloud Messaging, only for players who switch
them on.

## Data safety

**Does your app collect or share any of the required user data types?** Yes.
**Is all of the user data collected by your app encrypted in transit?** Yes.
**Account creation:** the game makes an anonymous account by itself: no user
name, password or sign-up. If the form offers "Other", choose it and
describe it so; do not choose "users can't create an account".
**Do you provide a way for users to request that their data is deleted?**
Yes, at `https://YOUR-GITHUB-NAME.github.io/delete.html`. In the game:
Settings > Friends and chat > Delete my account **(social)**. The website
must be online before you send the form. Without the social features, check
that the page still says what is right for that build.

"Shared" follows Google's meaning: AdMob uses data for its own ads business,
so what it gets is shared. Firebase works for us as a service provider, so
what only Firebase gets is collected, not shared.

| Data type in the form | Collected | Shared | Can players choose? | Purposes | What it is |
|---|---|---|---|---|---|
| Location: approximate location | Yes | Yes (AdMob) | Required | Advertising or marketing, Analytics, Fraud prevention | worked out from the IP address; the game never asks for location |
| Personal info: user IDs | Yes | No | Required | App functionality, Fraud prevention | a random player ID and invite code |
| Personal info: name **(social)** | Yes | No | Optional | App functionality | a player name, made up by the game or typed |
| Personal info: other info **(social)** | Yes | No | Optional | App functionality, Fraud prevention | only "16 or older: yes or no", asked before the chat; the birth date stays on the phone |
| Financial info: purchase history | Yes | No | Optional | Analytics | which product was bought; never payment details |
| Messages: other in-app messages **(social)** | Yes | No | Optional | App functionality, Fraud prevention | clan room and the room for everyone |
| App activity: app interactions | Yes | Yes (AdMob) | Required | Advertising or marketing, Analytics, App functionality, Fraud prevention | what is tapped, played and watched; answers to the game's own short questions; **(social)** minutes played a day |
| App activity: other user-generated content **(social)** | Yes | No | Optional | App functionality | clan name and description, reports |
| App info and performance: crash logs | Yes | No | Required | Analytics | Crashlytics |
| App info and performance: diagnostics | Yes | Yes (AdMob) | Required | Advertising or marketing, Analytics, Fraud prevention | such as start-up time and freezes |
| Device or other IDs | Yes | Yes (AdMob) | Required | Advertising or marketing, Analytics, App functionality, Fraud prevention | advertising ID, Firebase installation ID |

**Is this data processed ephemerally?** No, for every row.

Not collected: real name, email address, phone number, contacts, photos,
files, precise location, health data, payment details. The save file stays
on the phone (and in the player's own Android backup).

**Cloud save (Google Play Games)** is in the code and stays hidden until a
Play Games project is set up. If you set it up, the player's own Google
account keeps a copy of the save, only when the player signs in. Before you
do, look up Play Games Services in Google's data safety help, and add cloud
save to the privacy policy: it does not speak of it now.

What sends it, all of it in `pubspec.yaml`: Google Mobile Ads, Firebase
Analytics, Crashlytics, Authentication (anonymous), App Check (Play
Integrity), Cloud Functions and Firestore, Remote Config, Messaging.

### Check these before you send the form

The build machine could not open Google's own lists, only short summaries of
them, so compare the table with both pages once:

- AdMob: https://developers.google.com/admob/android/privacy/play-data-disclosure
  (one summary also names crash logs under what AdMob gets; if the page does,
  set "Crash logs" to Shared: Yes)
- Firebase: https://firebase.google.com/docs/android/play-data-disclosure

If ad partners (mediation) are ever added in AdMob, each needs its own look.

## Families / ads policy
The app is not in the Families programme and not directed at children.

## Store settings
- App category: Game > Simulation
- Contact details: support email (required), website (your GitHub Pages address)
