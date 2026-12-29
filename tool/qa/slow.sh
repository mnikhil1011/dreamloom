#!/usr/bin/env bash
# QA: what a slow phone shows while the town loads, and after a minute in another app.
# Usage: tool/qa/slow.sh name app.apk
set -u
N=$1; APK=$2; PKG=com.dreamloom.idle
adb uninstall $PKG >/dev/null 2>&1; adb install -r "$APK"
shot() {
  adb exec-out screencap -p > s.png
  python3 -c "
import base64, io, sys
from PIL import Image
i = Image.open('s.png').convert('RGB').resize((270, 570)); b = io.BytesIO(); i.save(b, 'JPEG', quality=55)
print('PIC', sys.argv[1], base64.b64encode(b.getvalue()).decode())" "$N-$1"
}
go() { adb shell am start -W -n $PKG/.MainActivity >/dev/null; }
echo "==== $N, stay ===="
adb logcat -c; T0=$(date +%s); go
for i in 1 2 3 4 5 6 7 8; do sleep 8; shot "stay-$(($(date +%s) - T0))s"; done
adb shell pidof $PKG || echo "FAIL: gone"
echo "==== $N, away ===="
adb shell am force-stop $PKG; adb shell pm clear $PKG; T0=$(date +%s); go; sleep 5; shot "away-before"
adb shell input keyevent HOME; sleep 45; go
for i in 1 2 3 4 5 6; do sleep 2; shot "back-$(($(date +%s) - T0))s"; done
adb logcat -d | grep -E "FATAL EXCEPTION|ANR in $PKG|>>> $PKG" && echo FAIL; echo DONE
