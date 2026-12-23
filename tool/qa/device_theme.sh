#!/usr/bin/env bash
# QA: does a theme colour change close and reopen the game, or crash it?
set -u
PKG=com.dreamloom.idle; OUT=qa-out; mkdir -p "$OUT"
log() { echo "=== [$(date +%T)] $*" | tee -a "$OUT/steps.txt"; }
count() { adb logcat -b events -d | grep -E "(wm|am)_relaunch.*$PKG" | tee "$OUT/relaunch.txt" | wc -l; }
adb logcat -G 16M; adb root >/dev/null 2>&1; sleep 3; adb logcat -c -b all
adb logcat > "$OUT/logcat-live.txt" 2>/dev/null & L=$!
adb install -r apk/app-release.apk | tail -1 | tee -a "$OUT/steps.txt"
theme() { adb shell "settings put secure theme_customization_overlay_packages '{\"android.theme.customization.system_palette\":\"$1\",\"android.theme.customization.accent_color\":\"$1\",\"android.theme.customization.color_source\":\"preset\",\"_applied_timestamp\":$(date +%s)000}'"; }
colours=(B52755 2E7D32 1565C0 F9A825)
for n in $(seq 1 12); do
  adb shell am force-stop $PKG; adb shell pm clear $PKG >/dev/null; sleep 2
  before=$(count); adb shell am start -W -n $PKG/.MainActivity >/dev/null 2>&1
  sleep $((1 + n % 4)); p1=$(adb shell pidof $PKG | tr -d '\r')
  theme "${colours[$((n % 4))]}"; sleep 25
  p2=$(adb shell pidof $PKG | tr -d '\r')
  log "start $n: relaunches $(( $(count) - before )), pid '$p1' -> '$p2', crash lines $(grep -cE "Fatal signal|FATAL EXCEPTION: main" "$OUT/logcat-live.txt")"
done
adb exec-out screencap -p > "$OUT/end.png"; adb logcat -b events -d | grep -c "wm_on_\|configuration_changed" | sed 's/^/events /' | tee -a "$OUT/steps.txt"
adb logcat -b events -d | grep "configuration_changed" | tail -20 > "$OUT/config.txt"; adb logcat -d -b crash > "$OUT/logcat-crash.txt"; kill $L
exit 0
