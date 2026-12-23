#!/usr/bin/env bash
# QA bug hunt on an emulator: installs the release APK and runs scripted
# scenarios (first launch, tutorial taps, kill/reopen, background, clock
# change, airplane mode, rotation, screen sizes, font scale, low memory,
# process death, monkey). Screenshots, UI dumps and logcat go to qa-out/.
set -u
PKG=com.dreamloom.idle
OUT=qa-out
APK=${APK:-build/app/outputs/flutter-apk/app-release.apk}
mkdir -p "$OUT"
step=0
log() { echo "=== [$(date +%T)] $*" | tee -a "$OUT/steps.txt"; }
shot() { step=$((step+1)); local n; n=$(printf '%02d-%s' "$step" "$1");
  adb exec-out screencap -p > "$OUT/$n.png" || true
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 && adb pull /sdcard/ui.xml "$OUT/$n.xml" >/dev/null 2>&1 || true
  echo "$OUT/$n.xml" > "$OUT/.last"; }
launch() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep "${1:-6}"; }
tap_label() { # tap the first element whose text/desc contains $1 (fresh dump)
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb pull /sdcard/ui.xml "$OUT/cur.xml" >/dev/null 2>&1
  local xy; xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "$1") || { log "  (no '$1' on screen)"; return 1; }
  adb shell input tap $xy; log "  tapped '$1' at $xy"; }
tap_exact() { # as tap_label, but the whole label must match
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml "$OUT/cur.xml" >/dev/null 2>&1
  local xy; xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "$1" --exact) || { log "  !!! no '$1' button on screen"; return 1; }
  adb shell input tap $xy; log "  tapped exactly '$1' at $xy"; }
dismiss() { # close "X isn't responding" and other system dialogs
  for _ in 1 2 3; do
    adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
    adb pull /sdcard/ui.xml "$OUT/cur.xml" >/dev/null 2>&1
    local xy; xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "isn't responding" >/dev/null && python3 tool/qa/ui.py "$OUT/cur.xml" "Close app") || return 0
    log "  dismissing a system dialog"; adb shell input tap $xy; sleep 2
  done; }
dreamlight() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb pull /sdcard/ui.xml "$OUT/cur.xml" >/dev/null 2>&1
  python3 tool/qa/ui.py "$OUT/cur.xml" x --all | grep -o "Dreamlight [^']*" | head -1; }
alive() { if adb shell pidof $PKG >/dev/null; then log "  process alive"; else log "  !!! PROCESS NOT RUNNING"; fi; }

# ring.py needs Pillow; say so loudly if it can't be had.
python3 -c "import PIL" 2>/dev/null || pip3 install --quiet --user pillow 2>&1 | tail -1 || true
python3 -c "import PIL" 2>/dev/null || echo "!!! Pillow missing: the guide circle can't be found" >> "$OUT/problems.txt"
adb logcat -c -b all
adb logcat -G 16M >/dev/null 2>&1 || true
adb shell getprop ro.build.version.sdk | tee "$OUT/sdk.txt"
adb root >/dev/null 2>&1; sleep 2

log "install"
adb install -r "$APK" | tee -a "$OUT/steps.txt"

log "0. let the emulator settle"
sleep 45; dismiss; adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS >/dev/null 2>&1

log "1. first launch (cold)"
adb shell am start -W -n $PKG/.MainActivity | tee -a "$OUT/steps.txt"
sleep 8; dismiss; shot first-launch; alive
python3 tool/qa/ui.py "$(cat $OUT/.last)" x --all > "$OUT/first-launch-labels.txt" || true

log "2. new player: Luma's story, then her finger tutorial (up to 12 minutes)"
# 1.3+: the story is tap-to-continue; the tutorial dims the town and
# circles what to tap. The circle has no accessibility node, so
# tool/qa/ring.py finds it in a screenshot. "Tap to continue" lines are
# tapped on Luma's bubble. While Luma waits (e.g. "spin 40 more"), the
# places she circled before are tapped by hand.
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml "$OUT/cur.xml" >/dev/null 2>&1; }
has() { grep -q "$1" "$OUT/cur.xml" 2>/dev/null; }
size=$(adb shell wm size | grep -o '[0-9]*x[0-9]*' | tail -1); W=${size%x*}; H=${size#*x}
t0=$(date +%s)
while [ $(( $(date +%s) - t0 )) -lt 90 ]; do
  dismiss; dump
  has 'Story, part' && break; has 'Tutorial' && break; has 'Town map' && break
  sleep 3
done
log "  first screen after $(( $(date +%s) - t0 )) s"
for i in $(seq 1 10); do
  dump; has 'Story, part' || break
  [ "$i" = 1 ] && shot story
  adb shell input tap $((W / 2)) $((H / 2)); sleep 2
done
has 'Story, part' && log "  !!! still on the story after 10 taps"
rings=""; last=""; loom=""; quiet=0; end=$(( $(date +%s) + ${TUTORIAL_S:-720} )); n=0
while [ "$(date +%s)" -lt "$end" ]; do
  dump; n=$((n+1))
  # A tap opened a sheet by accident: close it and carry on.
  if has 'Scrim' && ! has 'Tutorial'; then log "  closing a sheet"; adb shell input keyevent KEYCODE_BACK; sleep 1; continue; fi
  bubble=$(python3 tool/qa/luma.py "$OUT/cur.xml")
  # Luma waits without dimming ("Keep spinning!"): only no overlay and no
  # bubble three times running means the tutorial is over.
  if ! has 'Tutorial' && [ -z "$bubble" ]; then
    quiet=$((quiet+1)); [ "$quiet" -ge 3 ] && { log "  tutorial finished (no guide, no bubble)"; break; }
  else quiet=0; fi
  if [ "$bubble" != "$last" ]; then log "  Luma: $bubble"; last=$bubble; shot guide; fi
  # Luma's bubble ends with a new line and "Tap to continue"; the overlay's
  # own label ("Tutorial, Double tap to continue") must not match.
  if xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" $'\nTap to continue'); then
    adb shell input tap $xy; sleep 1; continue
  fi
  adb exec-out screencap -p > "$OUT/cur.png"
  ring=$(python3 tool/qa/ring.py "$OUT/cur.png" || true)
  if [ -n "$ring" ]; then
    adb shell input tap $ring
    case " $rings " in *" ${ring// /,} "*) ;; *) rings="$rings ${ring// /,}"; log "  circle at $ring";; esac
    loom=$ring
  else
    # Luma is waiting: work the places she circled, by hand.
    for r in $rings; do for _ in 1 2 3; do adb shell input tap ${r/,/ }; sleep 0.3; done; done
  fi
  sleep 1
  [ $((n % 30)) -eq 0 ] && { dismiss; log "  $(dreamlight)"; }
done
has 'Tutorial' && log "  !!! tutorial not finished after 12 minutes (last: $last)"
shot tutorial-progress
tap_label "Tab 3 of 5" || true; sleep 2
tap_label "Hire" || tap_label "Train" || true; sleep 1; shot keepers
tap_label "Tab 2 of 5" || true; sleep 2; shot upgrades
tap_label "Tab 1 of 5" || true; sleep 2; log "  $(dreamlight)"

if [ -z "${UX_ONLY:-}" ]; then
log "3. rapid taps on one spot (40 taps, no delay)"
xy=${loom:-"$((W / 2)) $((H / 2))"}
for i in $(seq 1 40); do adb shell input tap $xy & done; wait; sleep 2; shot rapid-taps; alive

log "3b. kill with Welcome back open, before Collect"
adb shell input keyevent KEYCODE_HOME; sleep 75; launch 5; dismiss; shot welcome-back-open; log "  $(dreamlight)"
adb shell am force-stop $PKG; sleep 1; launch 8; dismiss; shot after-kill-before-collect; log "  after reopen: $(dreamlight)"
tap_label "Collect" || true; sleep 1; log "  $(dreamlight)"

log "4. every tab"
for i in 1 2 3 4 5; do dismiss; tap_label "Tab $i of 5" || true; sleep 1.5; shot "tab-$i"; done
tap_label "Tab 1 of 5" || true
for d in Journal Friends Settings; do tap_label "$d" || true; sleep 1.5; shot "sheet-$d"; adb shell input keyevent KEYCODE_BACK; sleep 1; done

fi
log "4c. 1.5 UX: every sheet closes by X, tap outside, swipe down and Back"
open_sheet() { dump; has 'Scrim' || has 'Dismiss'; }
tap_label "Tab 1 of 5" || true; sleep 1
for d in Journal Friends Settings Goals; do
  for how in x outside swipe back; do
    # Android 9+ keeps a badged button's name out of the dump: the Journal
    # sits left of Friends.
    if [ $d = Journal ] && dump && ! has Journal && xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" Friends); then
      adb shell input tap $((${xy% *} - W * 117 / 1000)) ${xy#* }
    else tap_label "$d" >/dev/null || { log "  (no $d button)"; break; }; fi
    sleep 1.5; open_sheet || { log "  !!! $d did not open"; shot "ux-$d-not-open"; continue; }
    [ $how = x ] && shot "ux-$d"
    case $how in
      x) tap_label "Close" >/dev/null || log "  !!! $d has no Close";;
      # Below the status bar (Android 14's reaches y=128 here).
      outside) adb shell input tap $((W / 2)) $((H * 8 / 100));;
      swipe) y=$(python3 tool/qa/ui.py "$OUT/cur.xml" Close | cut -d' ' -f2); # from the sheet's own title
        adb shell input swipe $((W / 3)) $y $((W / 3)) $((H * 97 / 100)) 150;;
      back) adb shell input keyevent KEYCODE_BACK;;
    esac
    sleep 1.5
    if open_sheet; then log "  !!! $d stays open after: $how"; shot "ux-$d-stuck-$how"; adb shell input keyevent KEYCODE_BACK; sleep 1
    else log "  $d closes by $how"; fi
  done
done
log "4d. 1.5 UX: Back order"
tap_label "Tab 5 of 5" || true; sleep 1; adb shell input keyevent KEYCODE_BACK; sleep 1.5; shot ux-back-from-shop
adb shell input keyevent KEYCODE_BACK; sleep 1.5; shot ux-leave
dump; has 'Leave Dreamloom' && log "  Back on the Town asks before leaving" || log "  !!! no leave question"
adb shell input keyevent KEYCODE_BACK; sleep 1.5; dump
has 'Leave Dreamloom' && log "  !!! Back does not close the leave question"
alive
adb shell input keyevent KEYCODE_BACK; sleep 1.5; tap_exact "Leave"; sleep 3; dump
grep -q "package=\"$PKG\"" "$OUT/cur.xml" && log "  !!! still in the game after Leave" || log "  left the game"
launch 6; dismiss; shot ux-after-leave; alive
log "4e. 1.5 UX: station card, then a closed chip stays closed after a kill"
# The Moon Well: the middle of the map, a little above the screen's.
adb shell input swipe $((W / 2)) $((H * 46 / 100)) $((W / 2 + 1)) $((H * 46 / 100)) 900; sleep 0.5
# A hold works the well and offers "Open card" for 3 s: too short for a dump.
adb shell input tap $((W * 445 / 1000)) $((H * 345 / 1000)); sleep 1.5; shot ux-long-press
dump; if has 'Moon Well'; then
  log "  hold, then Open card: the well's card opens"
  adb shell input keyevent KEYCODE_BACK; sleep 1
else log "  !!! no card after a hold and Open card"; fi
dump; python3 tool/qa/ui.py "$OUT/cur.xml" x --all > "$OUT/map-labels-before.txt" || true
tap_exact "Close" || true; sleep 1; shot ux-chip-closed
adb shell am force-stop $PKG; sleep 1; launch 8; dismiss; dump; shot ux-chip-after-restart
python3 tool/qa/ui.py "$OUT/cur.xml" x --all > "$OUT/map-labels-after.txt" || true

if [ -z "${UX_ONLY:-}" ]; then
log "5. kill and reopen"
adb shell am force-stop $PKG; sleep 1; launch 8; shot reopen-after-kill; alive

log "6. home, background 75 s, return (welcome back needs helpers)"
adb shell input keyevent KEYCODE_HOME; sleep 75; launch 5; shot back-after-75s; alive

log "7. clock forward 3 hours while backgrounded"
adb shell input keyevent KEYCODE_HOME; sleep 2
adb shell settings put global auto_time 0
adb shell "date \$(date -d @\$(( \$(date +%s) + 10800 )) +%m%d%H%M%Y.%S)" 2>&1 | tee -a "$OUT/steps.txt" || \
  adb shell "date @\$(( \$(date +%s) + 10800 ))" | tee -a "$OUT/steps.txt"
launch 5; shot clock-forward-3h; alive
log "8. clock back 6 hours while running"
adb shell "date @\$(( \$(date +%s) - 21600 ))" | tee -a "$OUT/steps.txt"
sleep 5; shot clock-back-6h; alive
adb shell input keyevent KEYCODE_HOME; sleep 2; launch 5; shot clock-back-reopen; alive
adb shell settings put global auto_time 1

log "9. airplane mode"
adb shell cmd connectivity airplane-mode enable; sleep 2
adb shell am force-stop $PKG; launch 8; shot airplane-launch; alive
tap_label "Shop" || true; sleep 2
tap_label "Watch ad" || true; sleep 8; shot airplane-watch-ad; alive
tap_label "Restore purchases" || true; sleep 4; shot airplane-restore; alive
tap_label "Friends" || true; sleep 2; shot airplane-friends
tap_label "Share" || tap_label "Invite" || true; sleep 3; shot airplane-share; alive
adb shell input keyevent KEYCODE_BACK; sleep 1; adb shell input keyevent KEYCODE_BACK; sleep 1
adb shell cmd connectivity airplane-mode disable; sleep 3
launch 3

log "10. rotation (app is portrait-locked)"
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 1; sleep 3; shot rotated-landscape; alive
adb shell settings put system user_rotation 0; sleep 2

log "11. font scale 1.6 and 2.0"
adb shell settings put system font_scale 1.6; sleep 3; shot font-1.6; alive
tap_label "Shop" || true; sleep 1.5; shot font-1.6-shop
adb shell settings put system font_scale 2.0; sleep 3; shot font-2.0; alive
tap_label "Tab 1 of 5" || true; sleep 1.5; shot font-2.0-town
adb shell settings put system font_scale 1.0; sleep 2

log "12. small screen 480x854 @ 240dpi (320 dp wide)"
adb shell wm size 480x854; adb shell wm density 240; sleep 4; shot small-screen; alive
for t in Upgrades Shop Dawn; do tap_label "$t" || true; sleep 1.5; shot "small-$t"; done
adb shell wm size reset; adb shell wm density reset; sleep 3

log "14. low memory: trim-memory signals"
for lvl in RUNNING_MODERATE RUNNING_LOW RUNNING_CRITICAL; do adb shell am send-trim-memory $PKG $lvl; sleep 1; done
alive
adb shell input keyevent KEYCODE_HOME; sleep 2
adb shell am send-trim-memory $PKG COMPLETE; sleep 1
log "15. process death in background, return from recents"
adb shell am kill $PKG; sleep 2; adb shell pidof $PKG || log "  killed"
launch 8; shot after-process-death; alive

log "16. monkey: 4000 random events, 30 ms apart"
adb shell monkey -p $PKG --throttle 30 --pct-syskeys 0 --pct-appswitch 2 -s 4242 -v 4000 > "$OUT/monkey.txt" 2>&1
tail -5 "$OUT/monkey.txt" | tee -a "$OUT/steps.txt"
sleep 2; launch 4; shot after-monkey; alive

log "17. second monkey with seed 7, faster"
adb shell monkey -p $PKG --throttle 10 --pct-syskeys 0 -s 7 -v 3000 > "$OUT/monkey2.txt" 2>&1
tail -5 "$OUT/monkey2.txt" | tee -a "$OUT/steps.txt"
sleep 2; launch 4; shot after-monkey2; alive

log "18. save file"
adb shell run-as $PKG ls -la app_flutter/ 2>&1 | tee -a "$OUT/steps.txt" || \
  adb shell ls -la /data/data/$PKG/app_flutter/ | tee -a "$OUT/steps.txt"
adb shell cat /data/data/$PKG/app_flutter/save.json > "$OUT/save.json" 2>/dev/null || true

adb logcat -d -v time > "$OUT/logcat.txt" 2>&1
adb logcat -d -b crash > "$OUT/logcat-crash.txt" 2>&1 || true
adb shell dumpsys meminfo $PKG > "$OUT/meminfo.txt" 2>&1 || true
adb shell dumpsys gfxinfo $PKG > "$OUT/gfxinfo.txt" 2>&1 || true
ls /data/anr 2>/dev/null; adb shell ls /data/anr > "$OUT/anr-list.txt" 2>&1 || true
# Last: on API 34 the software-GPU emulator itself has died while drawing
# the town at 1600x2560. Everything else is collected by now.
log "19. tablet 1600x2560 @ 320dpi"
adb shell wm size 1600x2560; adb shell wm density 320; sleep 4; shot tablet; alive
timeout 60 adb shell dumpsys meminfo $PKG > "$OUT/meminfo-tablet.txt" 2>&1 || true
free -m | tee -a "$OUT/steps.txt"
tap_label "Tab 1 of 5" || true; sleep 1.5; shot tablet-town
sleep 5
if timeout 20 adb shell true 2>/dev/null; then alive; adb shell wm size reset; adb shell wm density reset
else log "  !!! THE EMULATOR DIED drawing the town at tablet size"; free -m | tee -a "$OUT/steps.txt"; fi

fi
adb logcat -d -v time > "$OUT/logcat.txt" 2>&1
adb logcat -d -b crash > "$OUT/logcat-crash.txt" 2>&1 || true
log "summary"
grep -E "FATAL EXCEPTION|ANR in|E/flutter|E/AndroidRuntime|Unhandled Exception|Application Not Responding" "$OUT/logcat.txt" | head -50 | tee "$OUT/problems.txt"
grep -c "" "$OUT/logcat-crash.txt" | tee -a "$OUT/steps.txt"
echo "----- crash buffer (first 250 lines) -----"
head -250 "$OUT/logcat-crash.txt"
echo "----- logcat: errors around the app -----"
grep -E "Fatal signal|DEBUG   :|AndroidRuntime|E/flutter|I/flutter|F/libc|backtrace|Abort message|Process com.dreamloom.idle|ActivityManager: (Start proc|Process).*dreamloom|Impeller|Vulkan|OpenGL" "$OUT/logcat.txt" | head -200
exit 0
