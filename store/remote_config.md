# Remote Config

Numbers that can be changed from the Firebase console without an update
(`lib/config/tuning.dart`). Nothing has to be set up: a value that is not
there, or is outside its range, leaves the game as built. A change reaches a
player at their second start after it is published.

Try income values in the simulator before publishing them:
`dart run tool/simulate_world.dart 180 --check --tune=income:1.2`

| Key (type: Number) | As built | Range | What it does |
|---|---|---|---|
| `income` | 1 | 0.5 to 2 | Times the town’s income |
| `moonstones` | 1 | 0.8 to 1.5 | Not used since 1.9 (moonstones come from Grand Works) |
| `sea_income` | 1 | 0.5 to 2 | Times the Sleepsea’s deepglow |
| `garden_income` | 1 | 0.5 to 2 | Times the Stargarden’s stardust |
| `dunes_income` | 1 | 0.5 to 2 | Times the caravans’ loads |
| `offers_a_day` | 20 | 0 to 40 | Most rewarded ads a day (0 turns them off) |
| `offers_after_minutes` | 3 | 3 to 600 | Minutes of play before the first ad offer |
| `visitor_pace` | 1 | 1 to 6 | Times the wait between dream visitors |
| `opening_until_day` | 0 | 0 to 40000 | Opening Night starts for new players until this day (days since 1970; 0 = always) |
| `review_on` | 1 | 0 to 1 | Whether the store’s review window may be asked for |
| `surveys_on` | 1 | 0 to 1 | Whether the day 3 and day 10 questions show |

On the day of the public launch, set `opening_until_day` to that day plus 60
(days since 1 January 1970), so Opening Night belongs to the first players.

## The festival calendar

`event_calendar` (type: String, a JSON text) switches festivals on, off or
to other days without an update. The app has a calendar of its own
(`lib/config/nights.dart`); an empty value leaves it as built. Full Moon
Nights and Nightmare Nights need nothing: the phone works out the moon.

```json
{
  "festivals": [
    {"id": "diwali", "from": "2029-11-04", "days": 3},
    {"id": "first_birthday", "from": "2028-02-01", "days": 2,
     "name": "Dreamloom’s Birthday", "line": "One year of dreams. Thank you!",
     "look": "fireworks", "light": "candle", "lights": "candles"}
  ],
  "off": ["hearts"],
  "weekends": {"order": ["star", "lantern", "sea", "fair", "theater"]}
}
```

- A festival the app knows needs only `id`, `from` and `days` (1 to 7). It
  replaces the built dates of that festival in the same year.
- A new one also needs `name` (28 letters at most), `line` (90) and `look`:
  silver, shadow, colours, lamps, crescent, lanterns, blossom, hearts,
  clouds, snow, fireworks or stars. `light` and `lights` name what is caught.
- Known ids: new_year, lunar_new_year, hearts, eid, sleep_day, holi, spring,
  star_rain, onam, diwali, winter; `off` also takes full_moon and new_moon.
- `weekends` sets the main events, Thursday to Sunday of every week: the
  themes of `order` take turns, round and round. Themes: star, lantern, sea,
  fair, theater, kite, picnic, treasure, lullaby, beacon, and any sent in
  `themes`. Left out, they are as above. Change it between Monday and
  Wednesday: an event that runs would stop.
- `themes` sends whole new main events (12 at most); put their `id` into
  `order` too, or they never come:

  ```json
  {"id": "snowball", "name": "Snowball Fair", "currency": "flakes",
   "blurb": "Snow fell in the middle of a dream. Come and play.",
   "thanks": "It melted. Thank you!",
   "icon": "loom_isles_cloud", "color": "#BFE2FF", "prize": "street_frog",
   "verb": "Throw", "verbs": "throws", "first": "Roll",
   "looms": [
     {"name": "Snowballs", "helper": "Pat", "icon": "loom_sweet", "color": "#FFFFFF"},
     {"name": "Snow forts", "helper": "Bo", "icon": "loom_isles_giant", "color": "#D9B8FF"},
     {"name": "Sledges", "helper": "Zip", "icon": "loom_flying", "color": "#9FD8FF"},
     {"name": "Snow moons", "helper": "Luma", "icon": "loom_space", "color": "#FFF1A8"}]}
  ```

  `id` is 3 to 16 small letters and not one of the built themes. Letters at
  most: name 24, currency 14, blurb 160, thanks 90, the three words 12 each,
  a loom's name 22, a helper's 12. Exactly four looms. The pictures are those
  of `GameEvents.icons` (`lib/config/events.dart`), the prizes those of
  `Week.prizes` (`lib/config/week.dart`); street_frog, street_coaster and
  show_cat are kept free for new themes. Costs and goals are the usual ones
  and can't be sent. The words show as sent, in every language. A theme with
  a mistake in it is left out whole. Leave a theme in place until its event
  is over.
- What can't be read is left out, never shown broken. Days begin at the
  player's own midnight. Change a festival before it begins, not during it.
- Dates that follow the moon: check them each year. Eid may move by a day
  with the sighting; the built ones have three days for that reason.
