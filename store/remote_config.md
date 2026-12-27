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
| `offers_a_day` | 20 | 0 to 20 | Most optional ad offers a day (0 turns them off) |
| `offers_after_minutes` | 30 | 30 to 600 | Minutes of play before the first ad offer |
| `visitor_pace` | 1 | 1 to 6 | Times the wait between dream visitors |
| `festival_shift_days` | 0 | -13 to 13 | Moves every festival by whole days (change it between two only) |
| `opening_until_day` | 0 | 0 to 40000 | Opening Night starts for new players until this day (days since 1970; 0 = always) |
| `review_on` | 1 | 0 to 1 | Whether the store’s review window may be asked for |
| `surveys_on` | 1 | 0 to 1 | Whether the day 3 and day 10 questions show |

On the day of the public launch, set `opening_until_day` to that day plus 60
(days since 1 January 1970), so Opening Night belongs to the first players.
