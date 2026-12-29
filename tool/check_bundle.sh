#!/usr/bin/env bash
# Checks a Play bundle before it is handed out: unsigned (the owner signs it
# with a key only they have), the right version, Android level and package,
# not debuggable. Then writes one APK made from this very
# bundle, signed with the public test key, for the emulator check.
#   tool/check_bundle.sh app.aab 2.0.1 20001 bundletool.jar out.apk
set -euo pipefail
aab="$1" name="$2" code="$3" jar="$4" out="$5"
fail() { echo "BUNDLE CHECK FAIL: $1"; exit 1; }
files=$(unzip -Z1 "$aab")
if grep -qiE '^META-INF/.*\.(SF|RSA|EC|DSA)$' <<< "$files"; then fail "it is signed"; fi
xpath() { java -jar "$jar" dump manifest --bundle "$aab" --xpath "$1"; }
is() {
  local got; got=$(xpath "$1")
  [ "$got" = "$2" ] || fail "$1 is '$got', not '$2'"
}
is /manifest/@package com.dreamloom.idle
is /manifest/@android:versionName "$name"
is /manifest/@android:versionCode "$code"
is /manifest/uses-sdk/@android:targetSdkVersion 36
[ "$(xpath /manifest/application/@android:debuggable)" != true ] || fail "it is debuggable"
# The game's own texts sit in libapp.so.
so=$(mktemp)
unzip -p "$aab" base/lib/arm64-v8a/libapp.so > "$so"
grep -qaF "${SITE_URL:?}/privacy.html" "$so" || fail "the privacy policy link is not $SITE_URL"
rm -f "$so"
key="$(dirname "$0")/../android/test-signing/dreamloom-test-public.jks"
rm -f "$out.apks"
java -jar "$jar" build-apks --bundle "$aab" --output "$out.apks" --mode universal \
  --ks "$key" --ks-pass pass:dreamloom-test --ks-key-alias dreamloom-test --key-pass pass:dreamloom-test
unzip -p "$out.apks" universal.apk > "$out"
rm -f "$out.apks"
echo "BUNDLE CHECK OK: $name ($code), unsigned, $(du -h "$aab" | cut -f1)"
