#!/usr/bin/env bash
# Prints the SHA-256 of the certificate that signed an APK (lowercase hex,
# no colons). Needs the Android SDK build-tools (present on CI runners).
# Usage: tool/apk_cert.sh app.apk
set -euo pipefail
apk="$1"
signer=$(ls -d "${ANDROID_HOME:-$ANDROID_SDK_ROOT}"/build-tools/*/apksigner | sort -V | tail -1)
"$signer" verify --print-certs "$apk" |
  sed -n 's/^Signer #1 certificate SHA-256 digest: //p' | tr -d ': ' | tr 'A-F' 'a-f'
