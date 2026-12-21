#!/usr/bin/env bash
# Release smoke test on a running emulator: installs the release APK
# (R8-shrunk, as players get it), starts it cold three times and fails if
# the app isn't running afterwards or anything landed in the crash log.
# Debug-mode integration tests can't catch shrinker problems.
set -u
PKG=com.dreamloom.idle
APK=${1:-build/app/outputs/flutter-apk/app-release.apk}
adb install -r "$APK" || exit 1
adb logcat -c -b all
fail=0
for i in 1 2 3; do
  adb shell am force-stop $PKG
  adb shell am start -W -n $PKG/.MainActivity
  sleep 12
  if adb shell pidof $PKG >/dev/null; then
    echo "launch $i: running"
  else
    echo "launch $i: NOT RUNNING"
    fail=1
  fi
done
crash=$(adb logcat -d -b crash)
if [ -n "$crash" ]; then
  echo "----- crash log -----"
  echo "$crash" | head -80
  fail=1
fi
anr=$(adb logcat -d | grep -E "ANR in $PKG|Application Not Responding" || true)
if [ -n "$anr" ]; then
  echo "----- ANR -----"
  echo "$anr"
  fail=1
fi
adb logcat -d | grep -E "E/flutter|F/libc" | head -40
exit $fail
