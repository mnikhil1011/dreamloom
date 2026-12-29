#!/usr/bin/env bash
# Signs the Google Play bundle in this folder with YOUR upload key.
# The first time it also makes that key. Nothing leaves your computer.
#   bash sign-mac-linux.sh
set -euo pipefail
cd "$(dirname "$0")"
key="${DREAMLOOM_KEY:-$HOME/dreamloom-upload.jks}"

if ! keytool -help >/dev/null 2>&1; then
  echo "Java is missing. Install it from https://adoptium.net, then run this again."
  exit 1
fi
in=$(ls dreamloom-play-*-unsigned.aab 2>/dev/null | head -1 || true)
if [ -z "$in" ]; then
  echo "No dreamloom-play-...-unsigned.aab next to this script."
  exit 1
fi
out="${in%-unsigned.aab}-signed.aab"

# Asked for by Java itself, so the password is never stored. (The build
# checks set DREAMLOOM_PASS to run this without a person.)
pass=()
if [ -n "${DREAMLOOM_PASS:-}" ]; then pass=(-storepass:env DREAMLOOM_PASS); fi

if [ ! -f "$key" ]; then
  echo "Making your upload key: $key"
  echo "Choose a password (6 or more characters). You do not see it while typing."
  keytool -genkeypair -keystore "$key" -storetype PKCS12 -alias upload \
    -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Dreamloom" ${pass[@]+"${pass[@]}"}
fi

echo "Signing. Type the password of your upload key when asked."
rm -f "$out"
jarsigner -keystore "$key" ${pass[@]+"${pass[@]}"} \
  -sigalg SHA256withRSA -digestalg SHA-256 -signedjar "$out" "$in" upload >/dev/null
jarsigner -verify "$out" | grep -q "jar verified" || { echo "Signing did not work."; rm -f "$out"; exit 1; }

echo
echo "Done. Upload this file to Play Console: $out"
echo "Keep a copy of $key and its password somewhere safe. Never share them."
