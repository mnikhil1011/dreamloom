#!/usr/bin/env bash
# Installs an APK on the running emulator or device, launches it cold and
# checks that the game really opens: the process stays alive, the town's
# first screen appears, and logcat shows no crash or ANR.
#
#   tool/apk_smoke.sh path/to/app.apk out_dir
#
# Leaves logcat.txt, ui.xml and screen.png in out_dir either way.
set -u
APK="$1"
OUT="${2:-smoke-out}"
PKG=com.dreamloom.idle
mkdir -p "$OUT"

fail() {
  echo "SMOKE FAIL: $*"
  adb logcat -d > "$OUT/logcat.txt" 2>/dev/null || true
  adb exec-out screencap -p > "$OUT/screen.png" 2>/dev/null || true
  echo "---- crash lines ----"
  grep -E "FATAL|AndroidRuntime|ANR in|Force finishing|Unhandled Exception|E/flutter|DartVM|libc  " "$OUT/logcat.txt" | head -80
  exit 1
}

# Whether the log in $1 shows this game crashing or hanging. Another app's
# crash on the emulator doesn't count: Android names the process on the line
# after "FATAL EXCEPTION", and native crashes name it between >>> and <<<.
our_crash() {
  grep -A3 "FATAL EXCEPTION" "$1" | grep -qE "Process: $PKG(:|,| |$)" && return 0
  grep -qE "ANR in $PKG|>>> $PKG(:[^ ]*)? <<<" "$1"
}

adb uninstall "$PKG" >/dev/null 2>&1 || true
adb install -r "$APK" || fail "install failed"
adb logcat -c
# Cold start, as when the icon is tapped.
adb shell am force-stop "$PKG"
adb shell am start -W -n "$PKG/.MainActivity" \
  -a android.intent.action.MAIN -c android.intent.category.LAUNCHER \
  || fail "could not start the activity"

ready=0
for i in $(seq 1 45); do
  sleep 2
  if ! adb shell pidof "$PKG" >/dev/null 2>&1; then
    fail "the app process died ${i}x2 s after launch"
  fi
  adb logcat -d > "$OUT/logcat.txt"
  if our_crash "$OUT/logcat.txt"; then
    fail "crash or ANR in logcat"
  fi
  # The town's bottom bar has a "Town" tab once the first screen is up.
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml "$OUT/ui.xml" >/dev/null 2>&1 || true
  if grep -q 'Town' "$OUT/ui.xml" 2>/dev/null; then
    ready=1
    echo "First screen up after about $((i * 2)) s"
    break
  fi
done
[ "$ready" = 1 ] || fail "the first screen never appeared"

# Stay a little longer: a crash a few seconds in counts too.
sleep 10
adb shell pidof "$PKG" >/dev/null 2>&1 || fail "the app died after showing the town"
adb logcat -d > "$OUT/logcat.txt"
if our_crash "$OUT/logcat.txt"; then
  fail "crash or ANR in logcat"
fi
adb exec-out screencap -p > "$OUT/screen.png"
echo "SMOKE OK"
