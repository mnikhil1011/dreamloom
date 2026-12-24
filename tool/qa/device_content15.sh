#!/usr/bin/env bash
# QA: the 1.5 fun and content items on an emulator, from a late save.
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
log "1. a late 1.4.1 save on 14 Jan 2027, 12:00 UTC"
adb shell settings put global auto_time 0; adb shell setprop persist.sys.timezone UTC
adb install -r "$APK" | tee -a "$OUT/steps.txt"; sleep 30
clock 011412002027.00
launch 15; adb shell am force-stop $PKG; sleep 1
python3 tool/qa/content15_save.py /tmp/save.json
DIR=/data/data/$PKG/app_flutter; ID=$(adb shell stat -c %u /data/data/$PKG | tr -d '\r')
adb shell mkdir -p $DIR; adb shell rm -f "$DIR/save.json*"; adb push /tmp/save.json $DIR/save.json >/dev/null
adb shell chown -R $ID:$ID $DIR; adb shell restorecon -R $DIR
clock 011412002027.00
launch 15; shot loaded; alive
log "2. Welcome back, then the notification question"
clear_popups; sleep 1; dump
has 'Want a nudge' || { sleep 3; clear_popups; dump; }
shot nudge-question; want 'Want a nudge' "the question comes after Welcome back"
tap "Yes please" || true; sleep 2; shot after-yes
if [ "$SDK" -ge 33 ]; then dump; tap "Allow" --exact || log "  !!! no Android prompt"; fi
clear_popups; shot town
log "3. Settings show the switches"
tap "Settings" --exact || tap "Settings"; find_scroll "event" ; shot settings-nudges; back
log "4. leave: what is planned"
adb shell input keyevent KEYCODE_HOME; sleep 4
adb shell dumpsys alarm > "$OUT/alarms-1.txt"; grep -c "NudgeReceiver" "$OUT/alarms-1.txt" | sed 's/^/  alarm lines: /' | tee -a "$OUT/steps.txt"
log "5. the alarms come late, at 01:00: nothing may show"
clock 011601002027.00; sleep 25; n=$(notes); [ -z "$n" ] && log "  ok: quiet at 01:00" || log "  !!! shown at 01:00: $n"
adb shell dumpsys alarm > "$OUT/alarms-2.txt"
log "6. by the afternoon they have come"
clock 011614002027.00; sleep 25; n=$(notes); log "  shown: ${n:-nothing}"; [ -n "$n" ] || log "  !!! nothing shown by 14:00"
adb shell cmd statusbar expand-notifications; sleep 2; shot shade; tap "keepers" || tap "Lantern Festival" || true; sleep 10; shot opened-from-notification
dump; has $PKG || { adb shell cmd statusbar collapse; launch 10; }; alive
[ -z "$(notes)" ] && log "  ok: notifications gone in the game" || log "  !!! still shown in the game: $(notes)"
clear_popups; shot town-festival
log "7. Lantern Festival"
event() { # $1 name
  tap "Tab 4 of 5"; tap "$1" || log "  !!! no way into $1"; sleep 2; shot "event-$2"; want 'Event looms' "$1 screen"
  for i in $(seq 1 25); do xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "$3") && adb shell input tap $xy; sleep 0.4; done; shot "event-$2-tapped"
  find_scroll "Goals pay out"; scroll; shot "event-$2-goals"; back; tap "Tab 1 of 5"; }
event "Lantern Festival" lantern "Paper lanterns"
log "8. Star Shower, two weeks later"
adb shell input keyevent KEYCODE_HOME; sleep 2; clock 013014002027.00; launch 12; alive; clear_popups; shot town-star
event "Star Shower" star "Sparks"
log "9. Journal: missions and the weekly chest"
journal; shot journal; tap "Missions" || true; shot missions; tap "Weekly" || true; shot weekly; want 'Weekly chest' "the weekly chest"; back; back
log "10. rare dreams"
journal; tap "Rare dreams" || tap "dreams" || true; shot dreams; scroll; scroll; scroll; shot dreams-end; back; back
log "11. Moon Tree ranks"
journal; find_scroll "Moon Tree"; tap "Moon Tree"; sleep 2; shot tree; tap "Moonlit ranks" || tap "Open Moonlit ranks"; shot ranks
tap "Income rank" || true; sleep 1; shot rank-ask; tap "Yes" || tap "Spend" || tap "Buy" || true; sleep 1; shot rank-bought; back; back; back; clear_popups
log "12. Dawn rank"
tap "Tab 4 of 5"; shot dawn; find_scroll "Dawn rank"; shot dawn-rank; tap "Tab 1 of 5"
log "13. kill and reopen: all kept"
adb shell am force-stop $PKG; launch 12; alive; clear_popups; shot reopened
adb pull $DIR/save.json "$OUT/save-end.json" >/dev/null 2>&1
adb logcat -d > "$OUT/logcat.txt"; adb logcat -d -b crash > "$OUT/logcat-crash.txt"
grep -E "FATAL EXCEPTION|ANR in $PKG|E/flutter" "$OUT/logcat.txt" > "$OUT/problems.txt"; true
log "summary"; wc -l < "$OUT/problems.txt" | tee -a "$OUT/steps.txt"
