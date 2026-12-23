#!/usr/bin/env bash
# QA playtest of the published Test build 1.5 as an update: play 1.4.1 for a
# few minutes, install 1.5 over it, and check that the save, the town and the
# keepers are all there. Then: launch times, sound, frame times, memory.
set -u
PKG=com.dreamloom.idle; OUT=qa-out; OLD=apk/dreamloom-test-1.4.1.apk; NEW=apk/dreamloom-test-1.5.apk
mkdir -p "$OUT"
log() { echo "=== [$(date +%T)] $*" | tee -a "$OUT/update-steps.txt"; }
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml "$OUT/cur.xml" >/dev/null 2>&1; }
has() { grep -q "$1" "$OUT/cur.xml" 2>/dev/null; }
step=0; shot() { step=$((step+1)); local n; n=$(printf 'u%02d-%s' $step "$1"); adb exec-out screencap -p > "$OUT/$n.png"; dump; cp "$OUT/cur.xml" "$OUT/$n.xml"; }
tap() { dump; local xy; xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" "$@") || return 1; adb shell input tap $xy; sleep 1.5; }
launch() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep "${1:-8}"; }
alive() { adb shell pidof $PKG >/dev/null && log "  process alive" || log "  !!! PROCESS NOT RUNNING"; }
save() { adb root >/dev/null 2>&1; sleep 2; adb wait-for-device; adb shell cat /data/data/$PKG/app_flutter/save.json > "$1" 2>/dev/null
  python3 - "$1" <<'PY' | tee -a "$OUT/update-steps.txt"
import json,sys
try:
    d=json.load(open(sys.argv[1])); d=d.get('game',d)
    print('  save', {k:(v if not isinstance(v,(list,dict)) else len(v)) for k,v in sorted(d.items())})
except Exception as e: print('  !!! save not readable:', e)
PY
}
python3 -c "import PIL" 2>/dev/null || pip3 install --quiet --user pillow || true
adb logcat -G 16M >/dev/null 2>&1; adb logcat -c -b all; sleep 40
adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS >/dev/null 2>&1

log "1. install 1.4.1 and play for 5 minutes"
adb install -r "$OLD" | tee -a "$OUT/update-steps.txt"; launch 20; dump
W=$(adb shell wm size | grep -o '[0-9]*x' | tail -1 | tr -d x); H=$(adb shell wm size | grep -o 'x[0-9]*' | tail -1 | tr -d x)
for _ in $(seq 1 12); do dump; has 'Story, part' || break; adb shell input tap $((W/2)) $((H/2)); sleep 2; done
rings=""; end=$(( $(date +%s) + 300 ))
while [ "$(date +%s)" -lt $end ]; do dump
  if has 'Scrim' && ! has 'Tutorial'; then adb shell input keyevent KEYCODE_BACK; sleep 1; continue; fi
  if xy=$(python3 tool/qa/ui.py "$OUT/cur.xml" $'\nTap to continue'); then adb shell input tap $xy; sleep 1; continue; fi
  adb exec-out screencap -p > "$OUT/cur.png"; ring=$(python3 tool/qa/ring.py "$OUT/cur.png" || true)
  if [ -n "$ring" ]; then adb shell input tap $ring; case " $rings " in *" ${ring// /,} "*) ;; *) rings="$rings ${ring// /,}";; esac
  else for r in $rings; do for _ in 1 2 3; do adb shell input tap ${r/,/ }; done; done; fi; sleep 0.7
done
shot old-town; adb shell input keyevent KEYCODE_HOME; sleep 3; save "$OUT/save-141.json"

log "2. install 1.5 over it"
adb shell am force-stop $PKG; adb install -r "$NEW" | tee -a "$OUT/update-steps.txt"
adb shell dumpsys package $PKG | grep -E "versionCode|versionName" | tee -a "$OUT/update-steps.txt"
adb shell am start -W -n $PKG/.MainActivity | grep -E "Status|Time" | tee -a "$OUT/update-steps.txt"
sleep 10; shot updated-first-screen; alive
for _ in 1 2 3; do tap "Collect" --exact || break; done
shot updated-town; for t in 2 3 4 5; do tap "Tab $t of 5"; shot "updated-tab-$t"; done; tap "Tab 1 of 5"
adb shell input keyevent KEYCODE_HOME; sleep 3; save "$OUT/save-15.json"

log "3. ten cold starts (the first 1.5 builds froze here)"
for i in $(seq 1 10); do adb shell am force-stop $PKG; sleep 1
  t=$(adb shell am start -W -n $PKG/.MainActivity | grep TotalTime | tr -dc 0-9); s=$(date +%s); ok=no
  for _ in $(seq 1 15); do dump; if has 'Tab 1 of 5'; then ok=yes; break; fi; sleep 1; done
  log "  start $i: window ${t} ms, town seen: $ok after $(( $(date +%s) - s )) s"; [ $ok = yes ] || shot "start-$i-no-town"; done

log "4. sound and frames, measured on a software-drawn emulator"
adb shell dumpsys media.audio_flinger > "$OUT/audio.txt" 2>&1; adb shell dumpsys audio | grep -i "$PKG\|state:started" | head -10 | tee -a "$OUT/update-steps.txt"
layer=$(adb shell dumpsys SurfaceFlinger --list | tr -d '\r' | grep "$PKG" | grep -i "SurfaceView\|BLAST" | tail -1)
log "  layer: $layer"; adb shell dumpsys SurfaceFlinger --latency-clear "'$layer'" >/dev/null 2>&1
for _ in 1 2 3; do adb shell input swipe $((W*3/4)) $((H/2)) $((W/4)) $((H/2)) 600; done
adb shell dumpsys SurfaceFlinger --latency "'$layer'" > "$OUT/frames.txt" 2>&1
python3 - "$OUT/frames.txt" <<'PY' | tee -a "$OUT/update-steps.txt"
import sys
t=[int(l.split()[1]) for l in open(sys.argv[1]) if len(l.split())==3 and l.split()[1].isdigit()]
t=[x for x in t if 0<x<2**62]; d=sorted((b-a)/1e6 for a,b in zip(t,t[1:]))
print('  frames', len(t), 'median ms', d[len(d)//2] if d else None, 'p95', d[int(len(d)*.95)] if d else None)
PY
adb shell dumpsys meminfo $PKG > "$OUT/meminfo-update.txt" 2>&1; grep -m1 "TOTAL" "$OUT/meminfo-update.txt" | tee -a "$OUT/update-steps.txt"
adb logcat -d -v time > "$OUT/logcat.txt" 2>&1; adb logcat -d -b crash > "$OUT/logcat-crash.txt" 2>&1
log "summary"; grep -E "FATAL EXCEPTION|ANR in|E/flutter|>>> $PKG" "$OUT/logcat.txt" "$OUT/logcat-crash.txt" | head -30 | tee "$OUT/problems.txt"
exit 0
