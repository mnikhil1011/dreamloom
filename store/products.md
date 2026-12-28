# In-app products

Create these in Play Console > Monetize with Play > Products > In-app
products. The IDs must match exactly. Prices are in rupees; Play converts
them for other countries.

| Product ID | Name | Description | Price | Type in the app |
|---|---|---|---|---|
| remove_ads | Remove ads | Ad rewards arrive instantly with no ad. | ₹299 | one-time (non-consumable) |
| starter_pack | Starter pack | 250 gems and a 12-hour 2x boost. Offered for 72 hours after the tutorial. | ₹99 | one-time |
| golden_loom | Golden loom | Permanent 2x income. | ₹399 | one-time |
| gems_60 | 60 gems | A first handful of gems. | ₹49 | consumable |
| gems_140 | 140 gems | A pouch of gems. | ₹99 | consumable |
| gems_400 | 400 gems | A jar of gems. | ₹249 | consumable |
| gems_900 | 900 gems | A chest of gems. | ₹499 | consumable |
| gems_2000 | 2,000 gems | A cart of gems. | ₹999 | consumable |
| gems_4500 | 4,500 gems | A vault of gems. | ₹1,999 | consumable |
| dream_jar | Dream jar | Every gem in your dream jar, plus 1 rare helper card. The odds are shown in the game. | ₹49 (suggested; not decided yet) | consumable |
| night_pass | Night Pass | All 30 gifts of one 30-day season: 335 gems, 60 shards and 18 helper cards. One payment, does not renew. The card odds are shown in the game. | ₹49 | consumable |
| midnight_pass | Midnight Pass | Both rows of one 30-day season, 60 gifts: 975 gems, 180 shards and 24 helper cards. One payment, does not renew. | ₹149 | consumable |
| midnight_upgrade | Midnight Pass upgrade | For owners of this season's Night Pass: adds the Midnight row, 30 gifts with 640 gems, 120 shards and 6 rarer cards. | ₹99 | consumable |
| pack_sleepsea | Moonsilver boat | Two hours of deepglow, a 4-hour 2x boost, and a moonsilver look for the boat and the diving bell. Offered for 48 hours after the first visit to the Sleepsea. | ₹149 | one-time |
| pack_stargarden | Sunrise gondola | Two hours of stardust, a 4-hour 2x boost, and a sunrise look for Ondo's gondola. Offered for 48 hours after the first visit to the Stargarden. | ₹149 | one-time |
| pack_dunes | Sunset caravan | Two hours of glimmer sand, a 4-hour 2x boost, and a sunset look for the caravans. Offered for 48 hours after the first visit to the Dunes. | ₹149 | one-time |

That makes 16.

All are "managed products"; the app consumes the gem packs itself after
granting them, and acknowledges the one-time products. Before the closed
test, add your own Google account as a licence tester (Play Console >
Settings > Licence testing) so test purchases are free.

# Rewarded ad units

Create these in AdMob > Apps > Dreamloom > Ad units, format **Rewarded**,
reward "1 reward". Each has its own unit so the earnings can be told apart.
Put each ID in `config/release.env` (never in git).

| Suggested name | Setting in release.env | Where the player finds it |
|---|---|---|
| Welcome back x2 | AD_UNIT_WELCOME_BACK | Doubles what the night made |
| Boost | AD_UNIT_BOOST | 2x income for a while |
| Shop gems | AD_UNIT_FREE_STARS | Gems in the Shop |
| Nightmare | AD_UNIT_NIGHTMARE | Ten more minutes of income after chasing one off |
| Second chest | AD_UNIT_DAILY_CHEST | Today's chest again |
| Minigame play | AD_UNIT_MINIGAME_PLAY | One more try |
| Island speed-up | AD_UNIT_ISLAND_SPEED | Half an hour off an island's timers |
| Island harvest | AD_UNIT_ISLAND_HARVEST | The same harvest again |
| Dream visitor | AD_UNIT_DREAM_VISITOR | A visitor's gift, every 3 to 5 minutes in the first hour, then 8 to 10 |
| Rush | AD_UNIT_RUSH | One building x3 for 3 minutes |
| Quicker builders | AD_UNIT_BUILD_CUT | Half an hour off a build (finishes a short one) |
| Dreamlight gift | AD_UNIT_LIGHT_GIFT | 15 minutes of income, from the Gifts button and the Shop |
| Card gift | AD_UNIT_CARD_GIFT | Two helper cards, from the Gifts button and the Shop |
| Rest of a price | AD_UNIT_FILL_GAP | Pays what a price is short of, up to 10 minutes of income, 3 a day |
| Pass points | AD_UNIT_PASS_POINTS | 5 points of the Night Pass, 3 a day |
| Shower of lights | AD_UNIT_NIGHT_SHOWER | Ten lights at once on a special night |
| Night treat | AD_UNIT_NIGHT_TREAT | The last treat of a special night again |
| Festival, half an hour | AD_UNIT_FESTIVAL_HASTE | 30 minutes of the weekend festival's takings at once |
