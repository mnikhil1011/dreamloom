#!/usr/bin/env bash
# QA: the Sleepsea (1.6) on an emulator, from a real 1.5 save and a late one.
set -u
PKG=com.dreamloom.idle; OUT=qa-out; mkdir -p "$OUT"; step=0
APK=${APK:-build/app/outputs/flutter-apk/app-release.apk}
log() { echo "=== [$(date +%T)] $*" | tee -a "$OUT/steps.txt"; }
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml "$OUT/cur.xml" >/dev/null 2>&1; }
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
answer() { for _ in 1 2 3 4 5 6; do rm -f "$OUT/cur.xml"; dump; has 'Tab 1 of 5' || has 'Rank ' || has 'content-desc="Collect"' && break; sleep 4; done; clear_popups; dump; has 'Want a nudge' && { tap "Not now" || tap "No" || back; sleep 1; clear_popups; }; }
pic() { step=$((step+1)); adb exec-out screencap -p > "$OUT/$(printf '%02d-%s' $step "$1").png"; }
play() { # $1 seconds: ping and grab all over the water
  local end=$(( $(date +%s) + $1 )); while [ "$(date +%s)" -lt $end ]; do
    for p in "50 40" "25 45" "75 45" "20 60" "50 62" "80 60" "35 72" "65 72"; do set -- $p; adb shell input tap $((W*$1/100)) $((H*$2/100)); done; done; }

if [ "${PART:-early}" = early ]; then
log "1. a 1.5 town (day 13, 36 Dawns) opens in 1.6, 14 Jan 2027 12:00 UTC"
adb shell settings put global auto_time 0; adb shell setprop persist.sys.timezone UTC
adb install -r "$APK" | tee -a "$OUT/steps.txt"; sleep 30; clock 011412002027.00
launch 15; put tool/qa/sea16_early.json; clock 011412002027.00; launch 15; alive; answer; shot town; sea loaded
log "2. the wreck, the letter and the boat"
# The map has no labels without a screen reader: the bay is low on the left.
for _ in 1 2 3; do back; dump; has 'Tab 1 of 5' && ! has 'Scrim' && break; done
for p in "18 66" "22 62" "14 70" "25 68" "30 64" "18 58"; do set -- $p; adb shell input tap $((W*$1/100)) $((H*$2/100)); sleep 2; dump
  if has 'letter' || has 'Mossback' || has 'bottle'; then shot letter; back; fi
  has 'Repair the boat' && { log "  the wreck opened at $p"; break; }; has 'Scrim' && back; done
shot wreck-sheet; tap "Repair the boat"; shot repaired; sea repaired
log "3. the first ride, left in the middle and taken again"
tap "Set sail"; sleep 2; pic ride-sail; frames ride; for _ in $(seq 1 12); do adb shell input tap $((W/2)) $((H/2)); done; pic ride-sail-2
adb shell input keyevent KEYCODE_HOME; sleep 5; launch 4; alive; pic ride-back
for _ in $(seq 1 40); do adb shell input tap $((W/2)) $((H*60/100)); sleep 0.5; done; pic ride-station
for i in 1 2 3 4 5 6 7 8; do adb shell input tap $((W/2)) $((H*60/100)); sleep 3; pic ride-on-$i; dump; has 'Dive: ' && break; done
want 'Dive: ' "the Sleepsea after the ride"; shot sea-first; sea arrived; mem sea-first
log "4. the first dive"
tap "Dive: "; sleep 2; pic dive-start; frames dive; play 25; pic dive-mid; mem dive; back; sleep 2; shot haul; sea dive1
tap "Plant the best" || tap "Lovely" || true; shot planted; tap "Claim the reward" || true; tap "Claim the reward" || true; shot goal
log "5. killed in the middle of a dive"
tap "Dive: "; sleep 2; play 20; pic dive2; adb shell input keyevent KEYCODE_HOME; sleep 3; adb shell am force-stop $PKG; sea killed-in-dive; launch 12; alive; answer; shot after-kill; want 'Rank' "still in the Sleepsea"
log "6. a new day in the middle of a dive"
sleep 20; tap "Dive: "; sleep 2; pic dive3; adb shell input keyevent KEYCODE_HOME; sleep 2; clock 011512002027.00; launch 6; pic dive3-next-day
for _ in 1 2 3 4 5 6; do back; done; answer; shot after-new-day; alive; sea new-day
log "7. every sheet"
for s in Bell Reef Station Finds; do tap "$s" || continue; shot "sheet-$s"; scroll; shot "sheet-$s-2"; back; done
tap "Rank" && { shot rank; back; }; tap "deepglow" && { shot glow; back; }
tap "Islands" && { shot map; back; }
elif [ "$PART" = layers ]; then
log "13. every layer, and the reef sheet"
adb shell settings put global auto_time 0; adb shell setprop persist.sys.timezone UTC
adb install -r "$APK" | tee -a "$OUT/steps.txt"; sleep 30; clock 011412002027.00; launch 15
put tool/qa/sea16_late.json; clock 011412002027.00; launch 15; answer; shot late
for l in Shallows Twilight Midnight Abyss Trench "Sleeping Heart"; do n=${l// /-}
  answer; tap "Choose a layer"; shot "layers-$n"; want 'Shallows' "the layer picker is open"
  tap "$l" || { back; continue; }; shot "picked-$n"; want "Dive: .*$l" "$l is picked"
  tap "Dive: "; sleep 2; play 15; pic "dive-$n"; back; sleep 2; shot "haul-$n"; back; alive; done
answer; dump; xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "Finds"); adb shell input tap $((W*36/100)) ${xy#* }; sleep 2; shot reef; want 'Reef\|reef' "the reef sheet"; scroll; shot reef-2; back; alive; sea layers
else
log "8. the clock back a month with a diver out (late town)"
adb shell settings put global auto_time 0; adb shell setprop persist.sys.timezone UTC
adb install -r "$APK" | tee -a "$OUT/steps.txt"; sleep 30; clock 011412002027.00; launch 15
put tool/qa/sea16_late.json; clock 011412002027.00; launch 15; answer; shot late; mem late
log "8a. the world map, at once and again"
for i in 1 2 3 4; do tap "Islands"; sleep 2; shot "map-$i"; alive; back; sleep 2; done; tap "Islands"; sleep 1; tap "Dream town" || tap "town"; sleep 5; shot town-late; alive; tap "Islands"; sleep 1; tap "Sleepsea"; sleep 5; shot again; frames late-page
for s in Bell Reef Station Finds; do tap "$s" || continue; shot "late-$s"; scroll; shot "late-$s-2"; back; done
tap "Station"; find_scroll "10 min" && tap "10 min"; shot diver-out; back; clock 121412002026.00; sleep 6; tap "Station"; shot diver-clock-back; back; clock 011412102027.00; sleep 4
log "9. dives in deep water"
tap "Choose a layer" && { shot layers; tap "Midnight" || back; }; tap "Dive: "; sleep 2; frames dive-deep; play 40; pic deep-1; play 30; pic deep-2; mem dive-deep; back; sleep 2; shot deep-haul; back
tap "Choose a layer" && { scroll; tap "Sleeping Heart" || back; }; sleep 60; tap "Dive: "; sleep 2; play 30; pic heart; back; sleep 2; shot heart-haul; back; sea late-dives
log "10. on its side, small, big text, offline, little memory"
adb shell settings put system accelerometer_rotation 0; adb shell settings put system user_rotation 1; sleep 4; shot sideways; tap "Dive: "; sleep 2; pic sideways-dive; back; sleep 2; back; adb shell settings put system user_rotation 0; sleep 3
adb shell settings put system font_scale 2.0; sleep 6; answer; shot font2; tap "Station" && { shot font2-station; back; }; adb shell settings put system font_scale 1.0; sleep 5
adb shell wm size 720x1280; adb shell wm density 360; sleep 6; answer; shot small; tap "Dive: "; sleep 2; pic small-dive; back; sleep 2; back; adb shell wm size reset; adb shell wm density reset; sleep 5
adb shell cmd connectivity airplane-mode enable; sleep 2; shot offline; alive; adb shell cmd connectivity airplane-mode disable
adb shell am send-trim-memory $PKG RUNNING_CRITICAL; sleep 2; alive; shot trimmed
log "11. home and back, ten times"
answer; for i in $(seq 1 5); do tap "Islands" >/dev/null; tap "Dream town" >/dev/null || tap "town" >/dev/null; sleep 4; [ $i = 1 ] && shot home; tap "Islands" >/dev/null; tap "Sleepsea" >/dev/null; sleep 4; done; alive; shot back-at-sea; mem trips
log "12. 5000 random touches in the sea"
adb shell monkey -p $PKG --pct-touch 85 --pct-motion 15 --throttle 40 -s 16 5000 > "$OUT/monkey.txt" 2>&1; tail -3 "$OUT/monkey.txt" | tee -a "$OUT/steps.txt"; sleep 5; alive; shot after-monkey
adb shell am force-stop $PKG; launch 12; alive; answer; shot reopened; sea end
fi
adb logcat -d > "$OUT/logcat.txt"; adb logcat -d -b crash > "$OUT/logcat-crash.txt"
grep -E "FATAL EXCEPTION|ANR in $PKG|E/flutter|flutter *: .*(rror|xception)" "$OUT/logcat.txt" > "$OUT/problems.txt"; true
log "summary"; wc -l < "$OUT/problems.txt" | tee -a "$OUT/steps.txt"; head -20 "$OUT/problems.txt"
exit 0
