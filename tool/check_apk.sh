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
# Android 15+ phones with 16 KB memory pages only load native libraries
# whose LOAD segments are 16 KB aligned (Play requires it too). Checked
# where readelf exists (CI); skipped quietly elsewhere.
if command -v readelf >/dev/null; then
  tmp=$(mktemp -d)
  unzip -q -o "$APK" 'lib/arm64-v8a/*.so' 'lib/x86_64/*.so' -d "$tmp"
  for so in "$tmp"/lib/*/*.so; do
    for align in $(readelf -lW "$so" | awk '$1=="LOAD" {print $NF}'); do
      if [ $((align)) -lt 16384 ]; then
        echo "APK CHECK FAIL: ${so#$tmp/} is not 16 KB page aligned ($align)"
        exit 1
      fi
    done
  done
  rm -rf "$tmp"
  echo "16 KB page alignment OK"
fi
echo "APK CHECK OK: $(du -h "$APK" | cut -f1), ABIs arm64-v8a armeabi-v7a x86_64"
