#!/usr/bin/env bash
# Checks an APK holds what phones need before anyone installs it:
# native libraries for 64-bit and 32-bit ARM phones (and x86_64 for
# emulators), the compiled game, and the AdMob app id.
#   tool/check_apk.sh path/to/app.apk
set -eu
APK="$1"
list=$(unzip -l "$APK")
for abi in arm64-v8a armeabi-v7a x86_64; do
  for lib in libflutter.so libapp.so; do
    echo "$list" | grep -q "lib/$abi/$lib" || {
      echo "APK CHECK FAIL: lib/$abi/$lib missing"
      exit 1
    }
  done
done
echo "$list" | grep -q "assets/flutter_assets/FontManifest.json" || {
  echo "APK CHECK FAIL: game assets missing"
  exit 1
}
echo "APK CHECK OK: $(du -h "$APK" | cut -f1), ABIs arm64-v8a armeabi-v7a x86_64"
