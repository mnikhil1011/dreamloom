#!/usr/bin/env bash
# QA: the published 1.9.0 APK, played, then 2.0.0 installed over it.
# Usage: tool/qa/upgrade.sh old.apk new.apk out_dir. Needs an emulator that allows adb root.
set -u
OLD=$1; NEW=$2; OUT=$3; PKG=com.dreamloom.idle; DIR=/data/data/$PKG
mkdir -p "$OUT"; bad=0
adb root; sleep 5; adb wait-for-device
find_save() { adb shell "find $DIR -name save.json" | tr -d '\r' | head -1; }
start() {
  adb logcat -c; adb shell rm -f /sdcard/ui.xml; adb shell am start -W -n $PKG/.MainActivity
  for _ in $(seq 45); do
    sleep 2; adb shell rm -f /sdcard/ui.xml; adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
    adb shell cat /sdcard/ui.xml 2>/dev/null | grep -q Town && { sleep "${1:-8}"; return; }
  done
  echo "FAIL: the town never came ($2)"; bad=1
}
shot() {
  adb exec-out screencap -p > "$OUT/$1.png"
  python3 -c "
import base64, io, sys
from PIL import Image
i = Image.open(sys.argv[1]).convert('RGB').resize((360, 760)); b = io.BytesIO(); i.save(b, 'JPEG', quality=60)
print('PIC', sys.argv[2], base64.b64encode(b.getvalue()).decode())" "$OUT/$1.png" "$1"
  adb shell rm -f /sdcard/ui.xml; adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  echo "TEXTS $1: $(adb shell cat /sdcard/ui.xml 2>/dev/null | grep -oE '(text|content-desc)="[^"]+"' | cut -d'"' -f2 | tr '\n' '|' | cut -c1-500)"
}
log() {
  adb logcat -d > "$OUT/$1.log"; grep -oE "DREAMLOOM start.*" "$OUT/$1.log" | tail -1
  if grep -qE "FATAL EXCEPTION|ANR in $PKG|>>> $PKG" "$OUT/$1.log"; then
    echo "FAIL: crash in $1"; grep -A12 -E "FATAL EXCEPTION|ANR in|>>> " "$OUT/$1.log" | head -40; bad=1; fi
  grep -E "[EW][ /]flutter" "$OUT/$1.log" | head -20; grep -E " $PKG|ActivityManager.*dreamloom" "$OUT/$1.log" | tail -5 | cut -c1-200
}
stop() {
  adb shell input keyevent HOME; sleep 6; adb shell "date; ls -la --full-time $DIR/app_flutter" ; adb shell am force-stop $PKG; sleep 2
  adb shell cat "$DIR/app_flutter/save.json" | python3 -c "import json,sys; d=json.load(sys.stdin); print('SAVED lastSeen', d['lastSeenMs'], 'light', d['dreamlight'], 'earned', d['totalEarned'], 'play', d['stats'].get('playSeconds'), 'TL', d.get('growth', {}).get('town'))"
}
size=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); W=${size%x*}; H=${size#*x}; echo "Screen $size"
for who in played save_n1 late30; do
  echo "==== $who ===="
  adb uninstall $PKG >/dev/null 2>&1
  adb install -r "$OLD" || { echo "FAIL: old install"; bad=1; }
  start 8 "$who old"
  if [ $who = played ]; then
    for i in $(seq 60); do adb shell input tap $((W / 2)) $((H * 45 / 100)); adb shell input tap $((W / 2)) $((H * 52 / 100)); done
  else
    stop; f=$(find_save); own=$(adb shell stat -c %u:%g "$f" | tr -d '\r'); echo "save at $f of $own"
    gunzip -c tool/qa/saves/$who.json.gz > "$OUT/$who-put.json"
    adb push "$OUT/$who-put.json" /data/local/tmp/put.json
    # Into the file the game made, so that owner and label stay as they were.
    adb shell "ls -lZ $f; cat /data/local/tmp/put.json > $f; ls -lZ $f; rm -f $f.bak $f.tmp"
    start 12 "$who old, save put in"
  fi
  shot $who-1-old; stop; log $who-1-old
  adb pull "$(find_save)" "$OUT/$who-old.json"
  adb install -r "$NEW" || { echo "FAIL: 2.0.0 won't install over 1.9.0"; bad=1; }
  start 12 "$who new"; shot $who-2-new
  adb shell input keyevent BACK; sleep 3; shot $who-3-back
  adb shell pidof $PKG >/dev/null || { adb shell am start -W -n $PKG/.MainActivity; sleep 8; }
  sleep 30; shot $who-4-later; stop; log $who-2-new
  adb pull "$(find_save)" "$OUT/$who-new.json"
  start 8 "$who again"; shot $who-5-again; stop; log $who-5-again
  adb pull "$(find_save)" "$OUT/$who-again.json"
  python3 tool/qa/compare.py "$OUT/$who-old.json" "$OUT/$who-new.json" "$OUT/$who-again.json" || bad=1
done
[ $bad = 0 ] && echo "UPGRADE OK" || { echo "UPGRADE HAS PROBLEMS"; exit 1; }
