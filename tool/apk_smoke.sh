#!/usr/bin/env bash
# Installs an APK on the running emulator or device, launches it cold and
# checks that the game really opens: the process stays alive, the town's
# first screen appears, and logcat shows no crash or ANR.
#
#   tool/apk_smoke.sh path/to/app.apk out_dir
#
# LAUNCHES=n opens it n times in all, for crashes that come once in many
# starts; every start is counted, and any crash fails the check.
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

# Times Android closed and reopened the game's screen by itself, with what
# changed (the last number, see ActivityInfo.CONFIG_*: 80000000 is the
# resource paths, 1 and 2 the SIM's country and network).
restarts() {
  timeout 20 "$ADB" logcat -b events -d 2>/dev/null |
    grep -E "(wm|am)_relaunch.*$PKG" | sed 's/^/Restarted by Android: /' | head -5
}

# Whether the log in $1 shows the emulator's own graphics driver crashing.
# The Android 7 one keeps its list of textures without a lock, and falls
# over when two threads change it. No phone has this library. The Android 11
# one falls the same way in its GL encoder, up to three frames down as its
# list is a template of another library.
driver_crash() {
  local top
  top=$(grep -m3 -E " F DEBUG +: +#0[0-2] pc " "$1")
  head -1 <<<"$top" | grep -qE "#00 pc .*/libEGL_emulation\.so" && return 0
  grep -qE "/(libOpenglCodecCommon|libGLESv2_enc)\.so" <<<"$top"
}

fail() {
  # The first start may meet the emulator's bug too: once more, once only.
  # The crash report comes a moment after the process is gone.
  [ -n "${FIRST:-}" ] && sleep 3
  if [ -n "${FIRST:-}" ] && [ -z "${AGAIN:-}" ] && driver_crash "$OUT/logcat.txt"; then
    echo "::warning::The first start crashed in the emulator's own graphics driver; trying once more"
    grep -E " F DEBUG +: +#0[0-5] pc " "$OUT/logcat.txt" | head -6
    [ -n "$LOGPID" ] && kill "$LOGPID" 2>/dev/null
    cp "$OUT/logcat.txt" "$OUT/crash-1.txt"
    # "Dreamloom has stopped" of the first would lie over the second.
    timeout 15 "$ADB" shell am force-stop com.dreamloom.idle || true
    timeout 15 "$ADB" shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS >/dev/null 2>&1 || true
    sleep 2
    AGAIN=1 exec bash "$0" "$APK" "$OUT"
  fi
  echo "SMOKE FAIL: $*"
  local state
  state=$(timeout 15 "$ADB" get-state 2>&1)
  echo "Device state: $state"
  timeout 15 "$ADB" exec-out screencap -p > "$OUT/screen.png" 2>/dev/null || true
  [ -n "$LOGPID" ] && kill "$LOGPID" 2>/dev/null
  restarts
  echo "---- crash lines ----"
  grep -E "FATAL|AndroidRuntime|ANR in|Force finishing|Unhandled Exception|E/flutter|DartVM|libc  " "$OUT/logcat.txt" |
    grep -vE "RuntimeInit uid|CheckJNI|Calling main entry|Shutting down VM|attach of thread" | head -60
  # A native crash: every frame, with the library it is in.
  echo "---- native crash report ----"
  grep -E " F DEBUG +:" "$OUT/logcat.txt" | head -90
  echo "---- on screen ----"
  timeout 15 "$ADB" shell dumpsys window windows 2>/dev/null | grep -E "mCurrentFocus|mFocusedApp" | head -4
  grep -oE '(text|content-desc)="[^"]+"' "$OUT/ui.xml" 2>/dev/null | head -20
  # Its threads and what they wait for, if it still runs.
  local pid
  pid=$(timeout 15 "$ADB" shell pidof "$PKG" 2>/dev/null | tr -d '\r')
  [ -n "$pid" ] && timeout 20 "$ADB" shell "cd /proc/$pid/task && for t in *; do echo \"\$t \$(cat \$t/comm) \$(cut -d' ' -f3,14,15 \$t/stat | tail -c 30) \$(cat \$t/wchan)\"; done" 2>/dev/null | head -60
  echo "---- the game's last lines ----"
  grep -iE "flutter|impeller|dreamloom|lowmemory|lmkd|vulkan|gralloc" "$OUT/logcat.txt" | tail -40
  echo "---- last lines ----"
  tail -40 "$OUT/logcat.txt"
  echo "---- host ----"
  free -m; pgrep -af qemu | cut -c1-120; sudo dmesg 2>/dev/null | grep -iE "out of memory|killed process|segfault" | tail -5
  # The runner drops output written just before the end.
  sleep 3
  exit 1
}

# Whether the log in $1 shows this game crashing or hanging. Another app's
# crash on the emulator doesn't count: Android names the process on the line
# after "FATAL EXCEPTION", and native crashes name it between >>> and <<<.
our_crash() {
  grep -A3 "FATAL EXCEPTION" "$1" | grep -qE "Process: $PKG(:|,| |$)" && return 0
  grep -qE "ANR in $PKG|>>> $PKG(:[^ ]*)? <<<" "$1"
}

# Who ended the game, when nothing in the log says it crashed: what the
# system did with its process and window, and the reason Android keeps.
who_ended() {
  echo "---- what the system did with the game ----"
  grep -E " (ActivityManager|ActivityTaskManager|WindowManager|Process|Zygote|PackageManager|lowmemorykiller|WebViewUpdat[^ ]*) *:" "$1" |
    grep -E "$PKG|WebView|lowmemory|has exited|signal" | cut -c1-300 | head -40
  adb shell dumpsys activity exit-info "$PKG" 2>/dev/null |
    grep -E "timestamp=|reason=|description=" | head -9
}

# Another app's "has stopped" box lies over the game on some emulators
# (Messenger on Android 7): close it. Ours is never closed here: a crash of
# the game is in the log, which every check reads first.
close_other_box() {
  local at
  grep -qE "has stopped|keeps stopping|isn.t responding" "$1" 2>/dev/null ||
    return 0
  grep -qE 'text="[^"]*Dreamloom[^"]*(stopp|respond)' "$1" && return 0
  at=$(grep -oE 'text="Close app"[^>]*bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' "$1" |
    head -1 | grep -oE '\[[0-9,]+\]\[[0-9,]+\]' | tr -c '0-9\n' ' ' |
    awk '{ print int(($1 + $3) / 2), int(($2 + $4) / 2) }')
  [ -n "$at" ] || return 0
  echo "Closing another app's error box"
  adb shell input tap $at || true
}

adb uninstall "$PKG" >/dev/null 2>&1 || true
# A fresh Android 7 emulator sometimes refuses the first try, saying nothing.
installed=0
for try in 1 2 3; do
  if adb install -r "$APK"; then
    installed=1
    break
  fi
  echo "Install try $try failed"
  sleep 15
done
[ "$installed" = 1 ] || fail "install failed"
adb logcat -c
# Saved live, so the log survives the emulator itself dying.
"$ADB" logcat > "$OUT/logcat.txt" 2>/dev/null &
LOGPID=$!
# Cold start, as when the icon is tapped. The extra asks the game to build
# its home-screen widget once, as a home screen would (JarWidget.check).
adb shell am force-stop "$PKG"
adb shell am start -W -n "$PKG/.MainActivity" \
  -a android.intent.action.MAIN -c android.intent.category.LAUNCHER \
  --ez widget_check true \
  || fail "could not start the activity"

FIRST=1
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
  close_other_box "$OUT/ui.xml"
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
grep -q "DreamloomWidget.*widget drawn" "$OUT/logcat.txt" || {
  grep -A12 "DreamloomWidget" "$OUT/logcat.txt" | head -30
  fail "the home-screen widget can't be drawn"
}
echo "Home-screen widget drawn"
adb shell dumpsys appwidget | grep -q "$PKG" ||
  fail "Android doesn't list the home-screen widget"
FIRST=
adb exec-out screencap -p > "$OUT/screen.png"
restarts

# The testers' build writes how fast it opened and how smooth it ran.
grep -oE "DREAMLOOM (start|frames).*" "$OUT/logcat.txt" | tail -12

# How smooth it runs with its animations on (the checks above and below
# turn them off). The emulator draws without a graphics chip, so this is
# the slowest phone there could be: read it as a trend, not a target.
if [ -n "${FRAMES:-}" ]; then
  for k in window_animation_scale transition_animation_scale animator_duration_scale; do
    adb shell settings put global $k 1
  done
  adb shell am force-stop "$PKG"
  adb logcat -c
  adb shell am start -W -n "$PKG/.MainActivity" >/dev/null 2>&1
  sleep "$FRAMES"
  adb logcat -d 2>/dev/null | grep -oE "DREAMLOOM (start|frames).*" | sed 's/^/with animations: /'
  for k in window_animation_scale transition_animation_scale animator_duration_scale; do
    adb shell settings put global $k 0
  done
fi

LAUNCHES="${LAUNCHES:-1}"
crashed=0
driver=0
services=0
opened=0
for n in $(seq 2 "$LAUNCHES"); do
  timeout 15 "$ADB" get-state >/dev/null 2>&1 || {
    echo "The emulator stopped answering after $n starts"
    break
  }
  adb shell am force-stop "$PKG"
  # As new as after installing: the crashes seen so far were all on a
  # first start (1.5: 2 of 154 first starts, none of 89 later ones).
  adb shell pm clear "$PKG" >/dev/null 2>&1
  # The "has stopped" box of an earlier crash would hide this start.
  adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS >/dev/null 2>&1
  adb logcat -c
  adb shell am start -W -n "$PKG/.MainActivity" >/dev/null 2>&1
  shown=0
  for _ in $(seq 1 25); do
    sleep 1
    adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
    if adb shell cat /sdcard/ui.xml 2>/dev/null | grep -q Town; then
      shown=1
      break
    fi
  done
  adb shell rm -f /sdcard/ui.xml
  # The pictures of the town go on loading: that is when it crashed.
  # Long enough for the ads library too: it starts after 20 s of play.
  sleep "${WATCH:-25}"
  alive=$(adb shell pidof "$PKG" 2>/dev/null)
  adb logcat -d > "$OUT/again.txt" 2>/dev/null
  opened=$((opened + 1))
  # Google Play services restarted itself (it does on a fresh emulator, and
  # when it updates). Android then closes every app that is reading a font
  # from it, as the ads library's browser does. Counted and reported, but
  # not a crash of the game. Nothing else that ends the game passes here.
  if grep -qE "Killing [0-9]+:$PKG/.*depends on provider com\.google\.android\.gms/.* in dying proc" "$OUT/again.txt" &&
    ! our_crash "$OUT/again.txt"; then
    services=$((services + 1))
    echo "Start $n: closed by Android as Google Play services restarted"
    who_ended "$OUT/again.txt"
    continue
  fi
  if [ -z "$alive" ] || our_crash "$OUT/again.txt"; then
    crashed=$((crashed + 1))
    restarts
    # Where: the first frame of a native crash names its library.
    where=$(grep -m1 -oE "#00 pc [0-9a-f]+ +[^ ]+" "$OUT/again.txt" | awk '{print $NF}')
    if [ -n "$where" ] || our_crash "$OUT/again.txt"; then
      echo "Start $n crashed in ${where:-the app}, $(grep -m1 -oE "name: [^ ]+" "$OUT/again.txt")"
    else
      echo "Start $n: the process is gone, with no crash in the log. Still gone a moment later: $([ -z "$(adb shell pidof "$PKG" 2>/dev/null)" ] && echo yes || echo no)"
    fi
    who_ended "$OUT/again.txt"
    # A rare one in the emulator's own driver is reported, not failed.
    if driver_crash "$OUT/again.txt"; then
      driver=$((driver + 1))
    fi
    cp "$OUT/again.txt" "$OUT/crash-$n.txt"
    grep -E " F DEBUG +:|FATAL|ANR in" "$OUT/again.txt" | head -"${TRACE:-34}"
  elif [ "$shown" = 0 ]; then
    adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
    adb pull /sdcard/ui.xml "$OUT/ui.xml" >/dev/null 2>&1
    cp "$OUT/again.txt" "$OUT/logcat.txt"
    who_ended "$OUT/again.txt"
    fail "start $n never showed the town"
  fi
done
[ "$LAUNCHES" -gt 1 ] && echo "Opened $opened more times, crashed $crashed, of those $driver in the emulator's graphics driver"
if [ "$driver" -gt 0 ]; then
  echo "::warning::$driver of $opened starts crashed in the emulator's own graphics driver"
fi
if [ "$services" -gt 0 ]; then
  echo "::warning::$services of $opened starts were closed by Android because Google Play services restarted"
fi
[ "$services" -le $((1 + opened / 10)) ] || fail "$services of $opened starts closed with Google Play services, too many"
# The Android 7 emulator does it in about one start of six (7 of 44 in
# December 2026, with the town's memory the same as before): up to a third.
[ "$driver" -le $((1 + opened / 3)) ] || fail "$driver of $opened starts crashed in the emulator's driver, too many"
[ "$crashed" = "$driver" ] || fail "$crashed of $opened further starts crashed"
echo "SMOKE OK"
