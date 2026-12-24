#!/usr/bin/env bash
# QA: the launch extras (offers, Night Pass, What's next, speed-ups) on an emulator.
set -u
PKG=com.dreamloom.idle; OUT=qa-out; mkdir -p "$OUT"; step=0
APK=${APK:-build/app/outputs/flutter-apk/app-release.apk}
log() { echo "=== [$(date +%T)] $*" | tee -a "$OUT/steps.txt"; }
# The town never stands still, so a dump can fail: never keep an old one.
dump() { rm -f "$OUT/cur.xml"; adb shell rm -f /sdcard/ui.xml; for _ in 1; do adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml "$OUT/cur.xml" >/dev/null 2>&1 && return 0; done; return 0; }
shot() { step=$((step+1)); local n; n=$(printf '%02d-%s' "$step" "$1"); adb exec-out screencap -p > "$OUT/$n.png" || true; dump; cp "$OUT/cur.xml" "$OUT/$n.xml" 2>/dev/null; }
has() { grep -q "$1" "$OUT/cur.xml" 2>/dev/null; }
tap() { dump; local xy; xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "$1" ${2:-}) || { log "  (no '$1')"; return 1; }; adb shell input tap $xy; log "  tapped '$1' at $xy"; sleep 1.5; }
want() { dump; if has "$1"; then log "  ok: $2"; else log "  !!! missing: $2"; fi; }
clock() { adb shell date "$1" >/dev/null 2>&1; log "  clock now $(adb shell date | tr -d '\r')"; }
launch() { adb shell am start -W -n $PKG/.MainActivity >/dev/null 2>&1; sleep "${1:-10}"; }
alive() { adb shell pidof $PKG >/dev/null && log "  process alive" || log "  !!! PROCESS NOT RUNNING"; }
notes() { adb shell dumpsys notification --noredact | grep -A60 "pkg=$PKG" | grep -E "android.title|android.text=" | sort -u | tr -d '\r'; }
clear_popups() { # chest, Welcome back, news, tiers: whatever is open
  for _ in 1 2 3 4 5 6 7 8; do
    dump
    if has 'Want a nudge'; then return; fi
    if has 'has stopped'; then log '  !!! the app has stopped'; adb shell input keyevent KEYCODE_BACK; sleep 1; launch 12; continue; fi
    if has 'isn.t responding'; then tap "Wait" || true
    elif has 'content-desc="Collect"'; then tap "Collect" --exact || true
    elif has 'Claim [0-9]* stars'; then tap "Claim " || true
    elif has 'Scrim' || has 'Dismiss'; then adb shell input keyevent KEYCODE_BACK; sleep 1.5
    else return; fi
  done; }
scroll() { adb shell input swipe $((W/2)) $((H*75/100)) $((W/2)) $((H*35/100)) 500; sleep 1; }
find_scroll() { for _ in 1 2 3 4 5 6 7 8; do dump; python3 tool/qa/ui.py "$OUT/cur.xml" "$1" >/dev/null && return 0; scroll; done; log "  !!! never found '$1'"; return 1; }
# Android 9+ keeps a badged button's name out of the dump: left of Friends.
journal() { dump; local xy; xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "Friends") || { log "  !!! no top bar"; return 1; }
  adb shell input tap $((${xy% *} - W*117/1000)) ${xy#* }; sleep 2; }
back() { adb shell input keyevent KEYCODE_BACK; sleep 1.5; }

adb logcat -c -b all; adb logcat -G 16M; adb root >/dev/null 2>&1; sleep 3
SDK=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); log "API $SDK"
size=$(adb shell wm size | grep -o '[0-9]*x[0-9]*' | tail -1); W=${size%x*}; H=${size#*x}
DIR=/data/data/$PKG/app_flutter
sea() { # what the save says of the sea
  adb pull $DIR/save.json "$OUT/cur-save.json" >/dev/null 2>&1; cp "$OUT/cur-save.json" "$OUT/save-$1.json" 2>/dev/null
  python3 - "$OUT/cur-save.json" "$1" <<'PY' | tee -a "$OUT/steps.txt"
import json,sys
try:
    d=json.load(open(sys.argv[1])); d=d.get('game',d); i=d['islands']; s=i['sea']
    print('  save', sys.argv[2], {k:i[k] for k in ('boatRepaired','bottleRead','visited','place')}, {k:s[k] for k in ('dives','reached','records','pearls','planted','deepglow','tank','air','tides','levels','goal','dreams','trips')}, 'dawns', d['dawnCount'], 'stars', d['stars'])
except Exception as e: print('  !!! save not readable', e)
PY
}
mem() { adb shell dumpsys meminfo $PKG > "$OUT/meminfo-$1.txt" 2>&1; log "  memory $1: $(grep -m1 -E 'TOTAL( PSS)?:?' "$OUT/meminfo-$1.txt" | tr -s ' ')"; }
frames() { # $1 name; plays 6 s of taps
  local layer; layer=$(adb shell dumpsys SurfaceFlinger --list | tr -d '\r' | grep "$PKG" | grep -i "SurfaceView\|BLAST" | tail -1)
  layer=$(echo "$layer" | sed 's/^RequestedLayerState{//; s/ parentId.*//')
  adb shell dumpsys SurfaceFlinger --latency-clear "'$layer'" >/dev/null 2>&1; sleep 4
  adb shell dumpsys SurfaceFlinger --latency "'$layer'" > "$OUT/frames-$1.txt" 2>&1
  python3 - "$OUT/frames-$1.txt" "$1" <<'PY' | tee -a "$OUT/steps.txt"
import sys
t=[int(l.split()[1]) for l in open(sys.argv[1]) if len(l.split())==3 and l.split()[1].isdigit()]
t=[x for x in t if 0<x<2**62]; d=sorted((b-a)/1e6 for a,b in zip(t,t[1:]))
print('  frames', sys.argv[2], len(t), 'median ms', d[len(d)//2] if d else None, 'p95', d[int(len(d)*.95)] if d else None)
PY
}
put() { adb shell am force-stop $PKG; sleep 1; ID=$(adb shell stat -c %u /data/data/$PKG | tr -d '\r')
  adb shell mkdir -p $DIR; adb shell rm -f "$DIR/save.json*"; adb push "$1" $DIR/save.json >/dev/null
  adb shell chown -R $ID:$ID $DIR; adb shell restorecon -R $DIR; }
answer() { for _ in 1 2 3 4 5 6; do rm -f "$OUT/cur.xml"; dump; has 'Town map' || has 'Rank ' || has 'content-desc="Collect"' && break; sleep 4; done; clear_popups; dump; has 'Want a nudge' && { at "Not now" 288 2025 || tap "No" || back; sleep 1; clear_popups; }; }
pic() { step=$((step+1)); adb exec-out screencap -p > "$OUT/$(printf '%02d-%s' $step "$1").png"; }
play() { # $1 seconds: ping and grab all over the water
  local end=$(( $(date +%s) + $1 )); while [ "$(date +%s)" -lt $end ]; do
    for p in "50 40" "25 45" "75 45" "20 60" "50 62" "80 60" "35 72" "65 72"; do set -- $p; adb shell input tap $((W*$1/100)) $((H*$2/100)); done; done; }


vals() { adb shell input keyevent KEYCODE_HOME; sleep 9; adb pull $DIR/save.json "$OUT/save-$1.json" >/dev/null 2>&1
  python3 - "$OUT/save-$1.json" "$1" <<'PY' | tee -a "$OUT/steps.txt"
import json,sys
try:
    d=json.load(open(sys.argv[1])); d=d.get('game',d); o=d.get('offers') or {}; l=d.get('launch') or {}
    print('  save',sys.argv[2],'moonstones',d['moonstones'],'stars',d['stars'],'used',o.get('used'),'blessed',o.get('blessed'),'open',[x['kind'] for x in o.get('open',[])],'pass',l.get('pass'),'opening',l.get('openingMs'),'packs',l.get('packUntil'),'chest',d.get('chestLastDay'),d.get('chestStreak'),'event',(d.get('event') or {}).get('id'))
except Exception as e: print('  !!! save not readable', e)
PY
  launch 4; }
start() { clock 011412002027.00; put "tool/qa/$1.json"; clock 011412002027.00; launch 25; alive; answer; }
plane() { if [ "$SDK" -ge 30 ]; then adb shell cmd connectivity airplane-mode $([ $1 = 1 ] && echo enable || echo disable); else adb shell settings put global airplane_mode_on $1; adb shell am broadcast -a android.intent.action.AIRPLANE_MODE --ez state $([ $1 = 1 ] && echo true || echo false) >/dev/null; fi; }
home() { for _ in 1 2 3 4; do dump; if has "Leave Dreamloom"; then tap "Stay" --exact; sleep 1; return; fi; has "Town map" && ! has "Scrim" && ! has "Leave Dreamloom" && return; back; done; }
at() { # $1 label, else the place $2 $3 (of 1080x2400 with a gesture bar)
  dump; local xy; xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "$1" 2>/dev/null) || { xy="$((W*$2/1080)) $((H*$3/2400-NAV))"; log "  ('$1' not read: tapping $xy)"; }
  adb shell input tap $xy; log "  '$1' at $xy"; sleep 2; }
jour() { home; dump; local xy; if xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "Settings" 2>/dev/null); then adb shell input tap $((${xy% *}-127*W/1080)) ${xy#* }; else log "  (no Settings label)"; adb shell input tap $((W*815/1000)) $((H*(SDK>30?875:600)/10000)); fi; sleep 3; }
NAV=0; [ "$(adb shell settings get secure navigation_mode | tr -d "\r")" = 2 ] || NAV=63
adb shell settings put global hide_error_dialogs 1; adb shell settings put global auto_time 0; adb shell setprop persist.sys.timezone UTC
[ -n "${FIRST:-}" ] && { adb install -r "$FIRST"; sleep 10; }
[ -z "${FIRST:-}" ] && adb install -r "$APK" | tee -a "$OUT/steps.txt"; sleep 30; clock 011412002027.00; launch 15

burst() { # $1 name, $2 $3 where to tap: pictures of the first moments after it
  adb shell "input tap $2 $3; for i in 1 2 3 4; do screencap -p /sdcard/b\$i.png; done; sleep 2; screencap -p /sdcard/b5.png"
  for i in 1 2 3 4 5; do adb pull /sdcard/b$i.png "$OUT/$1-$i.png" >/dev/null 2>&1; done; }
xy() { dump; python3 tool/qa/ui.py "$OUT/cur.xml" "$1" $2 2>/dev/null; }
jxy() { local p; if p=$(xy Settings); then echo $((${p% *}-127*W/1080)) ${p#* }; else echo $((W*815/1000)) $((H*(SDK>30?875:600)/10000)); fi; }
pics() { # $1 build: cold start, the Journal at once, then the pass, then an island offer
  start launch_extras; adb shell am force-stop $PKG; sleep 1; launch 14; answer; sleep 3
  burst "$1-journal" $(jxy); local p; p=$(xy "Night Pass") && burst "$1-pass" $p; home
  start launch_sea; sleep 2; p=$(xy "30 minutes less") || p="$((W*960/1080)) $((H*1749/2400-NAV))"; burst "$1-skip" $p; alive; }
type_in() { adb shell input text "$1"; sleep 1.5; }
tab() { tap "$1" --exact || tap "$1, something"; }
edit() { dump; local p; p=$(python3 tool/qa/ui.py "$OUT/cur.xml" x --edit) || { log "  !!! no text box"; return 1; }; adb shell input tap $p; sleep 1.5; }
nokb() { adb shell dumpsys input_method | grep -q "mInputShown=true" && back; return 0; }
gear() { local p; p=$(jxy); adb shell input tap $((${p% *}+127*W/1080)) ${p#* }; sleep 2; }
rules() { # month and year of birth, then I agree
  tap "Month"; sleep 1; tap "March" --exact || back; tap "Year"; sleep 1
  for i in $(seq 30); do dump; python3 tool/qa/ui.py "$OUT/cur.xml" "$1" --exact >/dev/null 2>&1 && break; adb shell input swipe $((W*66/100)) $((H*70/100)) $((W*66/100)) $((H*56/100)) 500; sleep 0.5; done
  tap "$1" --exact; shot "rules-$1"; tap "I agree"; sleep 2; }
social() { home; at "Friends" 770 1711; sleep 1; tab "$1"; sleep 2; }
enter() { # the room for everyone, by its button (new) or by typing (preview)
  social Chat; tap "Everyone"; sleep 2; shot "$1"
  if has "Read the rules"; then log "  asks the age before the room is shown"; tap "Read the rules"; else edit; type_in "Sweet%sdreams"; shot "$1-keyboard"; tap "Send" --exact; fi; sleep 1; shot "$1-ask"; }

if [ "$PART" = chat ] || [ "$PART" = chatnew ]; then
start launch_extras; log "K1. the room for everyone"
enter room; rules 2000; shot open
edit; type_in "Hello%sagain"; shot keyboard; tap "Send" --exact; sleep 2; nokb; shot said
edit; type_in "me@home"; tap "Send" --exact; shot stopped; nokb; sleep 2
tap "Sticker: heart"; sleep 2; shot sticker
log "K2. report a line, block a writer"
tap "Dream Tree is glowing"; sleep 1; shot line; tap "Report" --exact; sleep 1; shot why; tap "Rude"; sleep 2; shot reported
tap "Good luck this week"; sleep 1; tap "Block" --exact; sleep 2; shot blocked; vals chat; alive
log "K3. home and back with the chat open, then a cold start"
adb shell input keyevent KEYCODE_HOME; sleep 20; launch 5; shot resumed; adb shell am force-stop $PKG; launch 14; answer; alive
log "K3b. away with the keyboard open, three times"
social Chat; tap "Everyone"; sleep 1; for i in 1 2 3; do edit; adb shell dumpsys input_method | grep -q "mInputShown=true" && log "  keyboard open"; adb shell input keyevent KEYCODE_HOME; sleep 6; launch 6; shot away-$i; done; edit; shot typing-again; nokb
log "K4. add by code: wrong, own, right"
for code in NOPE99 DREAM-ME42 DREAM-BRAM; do social Friends; find_scroll "Add a friend"; tap "Add a friend"; sleep 1; [ $code = NOPE99 ] && shot add; edit; type_in $code; nokb; tap "Add" --exact; shot code-$code; done
log "K5. switches, delete the account, start anew"
home; gear; find_scroll "Friends and chat"; tap "Friends and chat"; sleep 1; shot safety; tap "Delete my account"; sleep 1; shot delete; tap "Delete" --exact; sleep 2; shot deleted; home; at "Friends" 770 1711; sleep 1; shot gone; vals gone; home; at "Friends" 770 1711; tap "Start anew"; sleep 2; shot anew; vals anew
elif [ "$PART" = new ]; then
log "N1. nightcaps"
start launch_extras; at "Friends" 770 1711; shot faces; tap "Oru the Owl"; sleep 1; shot face; home; at "Keepers" 540 2232; sleep 1; shot keepers; scroll; shot keepers-2
log "N2. the invite steps, text 1, 1.3 and 2"
for f in 1.0 1.3 2.0; do adb shell settings put system font_scale $f; sleep 4; home; at "Town" 130 2232; at "Friends" 770 1711; find_scroll "Invite a friend"; shot invite-$f; adb shell input swipe $((W/2)) $((H*50/100)) $((W/2)) $((H*70/100)) 500; sleep 1; shot invite-$f-up; done; adb shell settings put system font_scale 1.0; sleep 4
log "N3. clans"
social Clan; shot clans; tap "Join one now"; sleep 2; shot clan; dump; cp "$OUT/cur.xml" "$OUT/clan.xml"; tap "Open!"; sleep 2; shot chest-open; for i in 1 2 3 4; do scroll; shot clan-$i; done; tab Friends; sleep 1; shot dots
log "N4. why a line is stopped"
enter room; rules 2000
i=0; for l in "me@home" "call%s98765%s43210" "www.dream.com" "Sweet%sdreams" "Sweet%sdreams"; do i=$((i+1)); home; social Chat; tap "Everyone"; sleep 1; edit; type_in "$l"; tap "Send" --exact; shot said-$i; nokb; done; alive
log "N5. the league reminder"
[ "$SDK" -ge 33 ] && adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
start launch_league; social League; shot league-0; home; jour; tap "Missions"; sleep 1; shot missions; dump; xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "Claim"); set -- $xy; adb shell input tap $1 $(( $2 + 218 )); log "  claim at $1 $(( $2 + 218 ))"; sleep 2; shot claimed; social League; sleep 2; shot league-1
adb shell input keyevent KEYCODE_HOME; sleep 8; adb shell dumpsys alarm | grep -A6 "$PKG" | grep -E "when=|origWhen|tag=" | head -12 | tee -a "$OUT/steps.txt"
clock 011707592027.00; sleep 5; log "  before 8: [$(notes)]"; clock 011709152027.00; sleep 40; log "  after 9: [$(notes)]"; adb shell cmd statusbar expand-notifications; sleep 3; shot notice; adb shell cmd statusbar collapse
clock 011714002027.00; launch 8; answer; alive; sleep 2; log "  back in the game: [$(notes)]"; shot back
elif [ "$PART" = league ]; then
log "N5. the league reminder"
[ "$SDK" -ge 33 ] && adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
start launch_league; social League; shot league-0; home; jour; tap "Missions"; sleep 1; shot missions; dump; xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "Claim"); set -- $xy; adb shell input tap $1 $(( $2 + 218 )); log "  claim at $1 $(( $2 + 218 ))"; sleep 2; shot claimed; social League; sleep 2; shot league-1
adb shell input keyevent KEYCODE_HOME; sleep 8; adb shell dumpsys alarm | grep -A6 "$PKG" | grep -E "when=|origWhen|tag=" | head -12 | tee -a "$OUT/steps.txt"
clock 011707592027.00; sleep 5; log "  before 8: [$(notes)]"; clock 011709152027.00; sleep 40; log "  after 9: [$(notes)]"; adb shell cmd statusbar expand-notifications; sleep 3; shot notice; adb shell cmd statusbar collapse
clock 011714002027.00; launch 8; answer; alive; sleep 2; log "  back in the game: [$(notes)]"; shot back
elif [ "$PART" = pics ]; then
log "P1. pictures in 1.6.5"; pics old
adb shell am force-stop $PKG; adb install -r "$APK" | tee -a "$OUT/steps.txt"; sleep 20
log "P2. pictures in 1.6.6"; pics new; mem pics
elif [ "$PART" = season ]; then
for x in free4d free73h free70h; do log "S. no pass, $x left"; start late_$x; jour; tap "Night Pass"; shot $x; home; done
log "S4. no pass, the pass stays open over the moment the last three days begin"
start late_free73h; jour; tap "Night Pass"; adb shell input keyevent KEYCODE_HOME; sleep 9; clock 011412302027.00; launch 6; shot crossed; alive
log "S5. 20 hours left"; start launch_late; jour; tap "Night Pass"; shot late; home; at "Shop" 947 2232; shot late-shop; scroll; shot late-shop-2; vals late
for x in night paid both; do log "S6. $x"; start late_$x; jour; tap "Night Pass"; shot $x; home; vals $x
adb shell input keyevent KEYCODE_HOME; sleep 9; clock 011512002027.00; launch 8; answer; sleep 2; vals $x-next; jour; tap "Night Pass"; shot $x-next; done
elif [ "$PART" = update ]; then
log "U1. a town from 1.6.6, then the preview installed over it"
start launch_extras; vals before; adb shell am force-stop $PKG; adb install -r "$APK" | tee -a "$OUT/steps.txt"; launch 20; alive; answer; shot updated; vals updated
log "U2. a new player: Friends is in the Journal before the first Dawn"
adb shell pm clear $PKG >/dev/null; launch 25; for i in 1 2 3 4 5 6 7 8; do adb shell input tap $((W/2)) $((H/2)); sleep 2; done; shot new-town; jour; shot new-journal; tap "Friends"; shot new-friends; tab "Chat"; sleep 2; shot new-chat; alive
elif [ "$PART" = friends ]; then
start launch_extras; shot town; at "Friends" 770 1711; sleep 2; shot friends; scroll; shot friends-2; scroll; shot friends-3; back
log "F1. name and nightcap"
at "Friends" 770 1711; tap "Change your name"; sleep 1; shot name; tap "Sleepy Otter" || at "Name" 540 1200; type_in "XY"; shot name-typing; back; tap "Save"; sleep 2; shot name-saved
home; log "F2. a request, a gift to everyone, twice"
at "Friends" 770 1711; tap "Be friends with" || tap "Yes!"; sleep 2; shot asked; find_scroll "Send everyone a gift"; tap "Send everyone a gift"; sleep 2; shot gifts-sent
log "F3. add by code: wrong, own, right"
for code in NOPE99 DREAM-ME42 DREAM-BRAM; do find_scroll "Their code" || find_scroll "Send my link"; tap "Their code" || tap "DREAM-NOPE" ; type_in $code; adb shell input keyevent KEYCODE_ENTER; sleep 2; shot code-$code; home; at "Friends" 770 1711; done
log "F4. a profile, a visit, a sparkle, water, home"
tap "Oru the Owl"; sleep 1; shot profile; tap "Visit their town"; sleep 6; shot visit; tap "Leave a sparkle"; sleep 1; tap "Water the tree"; sleep 2; shot visit-after; tap "Back home" || back; sleep 2; shot back-home; alive
home; at "Friends" 770 1711; tap "Open"; sleep 2; shot gift-opened; home
log "F5. the league"
at "Friends" 770 1711; tab "League"; sleep 2; shot league; scroll; shot league-2; vals friends; mem friends
elif [ "$PART" = clans ]; then
start launch_extras; at "Friends" 770 1711; tab "Clan"; sleep 2; shot clans; scroll; shot clans-2; home
at "Friends" 770 1711; tab "Clan"; tap "Start your own"; sleep 1; shot clan-form; tap "Name of the clan"; type_in "Moon%sOwls"; shot clan-typing; back; home
at "Friends" 770 1711; tab "Clan"; tap "Join one now"; sleep 2; shot clan; scroll; shot clan-2; scroll; shot clan-3; vals clan
home; at "Friends" 770 1711; tab "Clan"; tap "Open!"; sleep 2; shot chest
log "C1. the chat for everyone: age, words, stickers, a bad line"
home; at "Friends" 770 1711; tab "Chat"; sleep 2; tap "Everyone"; sleep 2; shot chat
if has "Read the rules"; then tap "Read the rules"; else tap "Say something kind"; type_in "Sweet%sdreams"; shot keyboard; tap "Send" --exact; fi; sleep 1; shot rules; rules 2000; shot chat-open
tap "Say something kind" || true; type_in "Hello%sagain"; tap "Send" --exact; sleep 2; shot chat-said; back; sleep 1; tap "Sticker: heart"; sleep 1; shot chat-sticker
log "C2. report a line, block its writer"
tap "Dream Tree is glowing"; sleep 1; shot line; tap "Report" --exact; sleep 1; shot why; tap "Rude"; sleep 2; shot reported; dump; tap "Oru the Owl"; sleep 1; tap "Block" --exact; sleep 2; shot blocked
log "C3. closed and opened again, in the chat"
adb shell input keyevent KEYCODE_HOME; sleep 20; launch 5; shot chat-resumed; alive; adb shell am force-stop $PKG; launch 12; answer; alive; vals chat
log "C4. delete the account, start anew"
at "Settings" 1000 100; sleep 1; find_scroll "Friends and chat"; tap "Friends and chat"; sleep 1; shot safety; tap "Delete my account"; sleep 1; shot delete; tap "Delete" --exact; sleep 2; shot deleted; home; at "Friends" 770 1711; sleep 1; shot anew; tap "Start anew"; sleep 2; shot started; vals anew
log "C5. under 16"
home; put tool/qa/launch_extras.json; launch 20; answer; at "Friends" 770 1711; tab "Chat"; sleep 2; tap "Everyone"; sleep 1
if has "Read the rules"; then tap "Read the rules"; else tap "Say something kind"; type_in "Hi"; tap "Send" --exact; fi; sleep 1; rules 2014; shot young
elif [ "$PART" = rough ]; then
log "R1. big text and a small screen"
start launch_extras; adb shell settings put system font_scale 2.0; sleep 5
for t in Friends League Clan Chat; do home; at "Friends" 770 1711; tab "$t"; sleep 2; shot font2-$t; done
adb shell settings put system font_scale 1.0; adb shell wm size 720x1280; adb shell wm density 320; W=720; H=1280; sleep 5; adb shell am force-stop $PKG; launch 15; answer
for t in Friends League Clan Chat; do home; at "Friends" 726 1462; tab "$t"; sleep 2; shot small-$t; done
adb shell wm size reset; adb shell wm density reset; W=${size%x*}; H=${size#*x}; sleep 4
log "R2. no network"
adb shell am force-stop $PKG; plane 1; launch 15; answer; at "Friends" 770 1711; sleep 2; shot plane; plane 0
log "R3. 5000 random touches in the social pages"
home; at "Friends" 770 1711; adb shell monkey -p $PKG --pct-touch 85 --pct-motion 15 --throttle 40 -s 23 5000 > "$OUT/monkey.txt" 2>&1; tail -3 "$OUT/monkey.txt" | tee -a "$OUT/steps.txt"; sleep 5; alive; shot after-monkey; adb shell am force-stop $PKG; launch 12; alive; answer; shot reopened; mem rough
elif [ "$PART" = offers ]; then
log "1. a Dawn blessing with no network"
plane 1; start launch_ads; shot offline-offer; at "Watch ad" 792 2025; sleep 12; shot offline-after; alive; vals offline
plane 0; sleep 15
log "2. the same with a network: a test ad"
start launch_ads; shot online-offer; at "Watch ad" 792 2025; for i in 1 2 3; do sleep 5; pic ad-$i; done; sleep 30; shot ad-end; tap "Close" || back; sleep 3; shot after-ad; alive; vals online
log "3. Remove ads: six quick taps are paid once"
start launch_noads; shot noads-offer; dump; xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "Take it") || xy="$((W*792/1080)) $((H*2025/2400-NAV))"; adb shell "for i in 1 2 3 4 5 6; do input tap $xy; done"; sleep 3; shot noads-after; vals noads
log "4. Not now"
start launch_noads; at "Not now" 288 2025; sleep 2; shot not-now; vals not-now
elif [ "$PART" = pass ]; then
start launch_extras; shot town
log "5. no pass: the journal, the offers, and playing on"
jour; shot journal; tap "Night Pass"; shot pass; scroll; shot pass-odds; vals pass-none; home
jour; tap "next"; shot next; scroll; shot next-2; scroll; shot next-3; home
log "5a. a Night Pass bought late: every step reached"
start launch_night; jour; shot night-journal; tap "Night Pass"; shot night-pass; scroll; shot night-upgrade; tap "Take every"; sleep 3; shot night-taken; vals night
log "5b. a Midnight Pass: both rows"
start launch_midnight; jour; tap "Night Pass"; shot midnight-pass; tap "Take every"; sleep 3; shot midnight-taken; vals midnight
log "5c. the season ends with gifts not taken, one pass paid ahead"
start launch_ahead; vals ahead-before; adb shell input keyevent KEYCODE_HOME; sleep 9; clock 021512002027.00; launch 8; answer; sleep 3; vals ahead-after
log "5d. the season's last day: no sale (1.6.5)"
start launch_late; jour; tap "Night Pass"; shot late-pass; home; at "Shop" 947 2232; scroll; scroll; shot late-shop; scroll; shot late-shop-2; vals late
start launch_extras
log "6. the Shop"
at "Shop" 947 2232; shot shop; for i in 2 3 4 5; do scroll; shot shop-$i; done
log "7. big text and a small screen"
adb shell settings put system font_scale 2.0; sleep 6; jour; tap "Night Pass"; shot font2-pass; back; back; adb shell settings put system font_scale 1.0; sleep 5
log "8. 40 days on, then back"
adb shell input keyevent KEYCODE_HOME; sleep 9; clock 022312002027.00; launch 8; answer; shot day40; vals day40
adb shell input keyevent KEYCODE_HOME; sleep 9; clock 011412302027.00; launch 8; answer; shot clock-back; vals clock-back
elif [ "$PART" = extras ]; then
log "12. a new player's first minutes"
shot first; for i in 1 2 3 4 5 6 7 8; do adb shell input tap $((W/2)) $((H/2)); sleep 2; done; shot first-2; alive
log "13. Opening Night, from the town's chip"
start launch_extras; shot town; at "Opening Night" 680 2067; sleep 2; shot opening; scroll; shot opening-2; scroll; shot opening-3; back; home
log "14. What's next from the map's telescope, and every pack"
at "Islands" 964 1906; sleep 3; shot map; adb shell input tap $((W*83/100)) $((H*8/100)); sleep 2; shot telescope; back; back; home
at "Shop" 947 2232; shot packs; scroll; shot packs-2; scroll; shot packs-3; scroll; shot packs-4; scroll; shot packs-5; at "Dawn" 743 2232; shot dawn; vals extras
log "15. the clock 400 days ahead, then right again (#58)"
start launch_new; vals before; adb shell input keyevent KEYCODE_HOME; sleep 9; clock 021812002028.00; launch 8; answer; sleep 3; vals ahead; adb shell input keyevent KEYCODE_HOME; sleep 9; clock 011412202027.00; launch 8; answer; sleep 3; shot clock-right; vals right
log "16. the daily chest after two missed days, then the next day"
start launch_chest; tap "Claim " || true; sleep 3; vals chest; adb shell input keyevent KEYCODE_HOME; sleep 9; clock 011512002027.00; launch 10; shot chest-next-welcome; at "Collect" 303 1997; sleep 3; shot chest-next-day; at "Claim " 540 1775; sleep 3; vals chest-next
elif [ "$PART" = starts ]; then
log "17. twenty cold starts of a late town"
put tool/qa/launch_extras.json; bad=0; for i in $(seq 20); do adb shell am force-stop $PKG; sleep 1; launch 14; adb shell pidof $PKG >/dev/null || { bad=$((bad+1)); log "  start $i: not running"; }; done; log "  $bad of 20 starts failed"; shot last-start
else
log "9. an island speed-up and an island offer"
start launch_sea; shot sea; tap "30 minutes less"; shot speed; tap "Take it" || tap "Yes" || true; sleep 2; shot speed-after; vals speed
log "10. a dive, and the offer after it"
answer; at "Dive: " 540 2050; play 25; back; sleep 2; shot haul; tap "Plant the best" || tap "Lovely"; sleep 2; shot sea-offer; tap "Take it"; sleep 2; shot sea-offer-after; vals sea-offer
log "10a. the Station's divers (no 0% more)"
start launch_sea; at "Station" 540 2170; sleep 2; shot station
log "10b. a full Stargarden"
start launch_garden; pic garden; sleep 20; pic garden-2; alive
log "11. 5000 random touches"
start launch_noads; adb shell monkey -p $PKG --pct-touch 85 --pct-motion 15 --throttle 40 -s 17 5000 > "$OUT/monkey.txt" 2>&1; tail -3 "$OUT/monkey.txt" | tee -a "$OUT/steps.txt"; sleep 5; alive; shot after-monkey; adb shell am force-stop $PKG; launch 12; alive; answer; shot reopened
fi
adb logcat -d > "$OUT/logcat.txt"; adb logcat -d -b crash > "$OUT/logcat-crash.txt"
grep -E "FATAL EXCEPTION|ANR in $PKG|E/flutter|flutter *: .*(rror|xception)" "$OUT/logcat.txt" > "$OUT/problems.txt"; true
log "summary"; wc -l < "$OUT/problems.txt" | tee -a "$OUT/steps.txt"; head -20 "$OUT/problems.txt"
exit 0
