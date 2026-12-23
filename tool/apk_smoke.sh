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

# adb waits forever for an emulator that froze or died, so every call has a
# limit.
ADB=$(command -v adb)
adb() { timeout 180 "$ADB" "$@"; }
LOGPID=

fail() {
  echo "SMOKE FAIL: $*"
  local state
  state=$(timeout 15 "$ADB" get-state 2>&1)
  echo "Device state: $state"
  timeout 15 "$ADB" exec-out screencap -p > "$OUT/screen.png" 2>/dev/null || true
  [ -n "$LOGPID" ] && kill "$LOGPID" 2>/dev/null
  echo "---- crash lines ----"
  grep -E "FATAL|AndroidRuntime|ANR in|Force finishing|Unhandled Exception|E/flutter|DartVM|libc  " "$OUT/logcat.txt" | head -80
  # A native crash: every frame, with the library it is in.
  echo "---- native crash report ----"
  grep -E " F DEBUG +:" "$OUT/logcat.txt" | head -90
  echo "---- the game's last lines ----"
  grep -iE "flutter|impeller|dreamloom|lowmemory|lmkd|vulkan|gralloc" "$OUT/logcat.txt" | tail -40
  echo "---- last lines ----"
  tail -40 "$OUT/logcat.txt"
  echo "---- host ----"
  free -m; pgrep -af qemu | cut -c1-120; sudo dmesg 2>/dev/null | grep -iE "out of memory|killed process|segfault" | tail -5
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
# Saved live, so the log survives the emulator itself dying.
"$ADB" logcat > "$OUT/logcat.txt" 2>/dev/null &
LOGPID=$!
# Cold start, as when the icon is tapped.
adb shell am force-stop "$PKG"
adb shell am start -W -n "$PKG/.MainActivity" \
  -a android.intent.action.MAIN -c android.intent.category.LAUNCHER \
  || fail "could not start the activity"

ready=0
for i in $(seq 1 45); do
  sleep 2
  if ! adb shell pidof "$PKG" >/dev/null 2>&1; then
    [ "$(timeout 15 "$ADB" get-state 2>/dev/null)" = device ] ||
      fail "the emulator stopped answering, check $i after launch"
    fail "the app process died, check $i after launch"
  fi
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
sleep 1
kill "$LOGPID" 2>/dev/null
if our_crash "$OUT/logcat.txt"; then
  fail "crash or ANR in logcat"
fi
adb exec-out screencap -p > "$OUT/screen.png"
echo "SMOKE OK"
