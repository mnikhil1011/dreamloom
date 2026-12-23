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


# QA: which part of "late Sleepsea -> world map" kills the emulator.
watch() { while true; do echo "$(date +%T) $(ps -eo rss,comm | grep -i qemu | awk '{s+=$1} END {print int(s/1024)}') MB qemu, $(free -m | awk '/Mem:/ {print $7}') MB free"; sleep 1; done; }
watch > "$OUT/host.txt" & WP=$!
adb logcat -b all > "$OUT/logcat-live.txt" & LP=$!
if [ "${GDB:-}" = 1 ]; then sudo apt-get install -y gdb >/dev/null 2>&1; QP=$(pgrep -f qemu-system | head -1); echo "gdb on $QP"
sudo gdb -p "$QP" -batch -ex "set pagination off" -ex "handle SIGUSR1 SIGUSR2 SIGPIPE SIGALRM SIGIO SIGCHLD nostop noprint pass" -ex continue -ex "info signals SIGSEGV" -ex bt -ex "info registers" -ex "x/6i \$pc" -ex "thread apply all bt 8" > "$OUT/gdb.txt" 2>&1 & sleep 25; fi
save=tool/qa/sea16_late.json; [ -f tool/qa/v_$PART.json ] && save=tool/qa/v_$PART.json
adb shell settings put global auto_time 0; adb shell setprop persist.sys.timezone UTC
adb install -r "$APK"; sleep 20; clock 011412002027.00; launch 15
put $save; clock 011412152027.00; [ "$PART" = still ] && adb shell settings put global animator_duration_scale 0
launch 15; answer; sleep 3; answer; shot start; mem start; alive
case $PART in
stay) for i in $(seq 1 12); do sleep 15; pic "stay-$i"; alive; mem "stay-$i"; done ;;
sheet) for i in 1 2 3; do tap Station; sleep 3; pic "sheet-$i"; alive; back; sleep 3; done
  python3 tool/qa/ui.py "$OUT/cur.xml" Guide; adb shell input tap $((W*94/100)) $((H*8/100)); sleep 5; pic guide; alive ;;
*) for i in 1 2 3 4; do tap "Islands"; for k in 1 2 3; do pic "map-$i-$k"; sleep 1; done; alive; back; sleep 3; done; mem end ;;
esac
timeout 10 adb logcat -d -b crash > "$OUT/logcat-crash.txt"; kill $WP $LP
sudo dmesg | tail -60 > "$OUT/dmesg.txt"; tail -5 "$OUT/dmesg.txt"; tail -80 "$OUT/host.txt" | awk 'NR%4==0'
ls -laR /tmp/android-runner > "$OUT/crashdb.txt" 2>&1
exit 0
