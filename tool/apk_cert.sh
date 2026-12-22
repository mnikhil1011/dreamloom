#!/usr/bin/env bash
# Prints the SHA-256 of the certificate that signed an APK (lowercase hex,
# no colons). Needs the Android SDK build-tools (present on CI runners).
# apksigner's full report goes to stderr, for the build log. Fails if no
# certificate digest is found.
# Usage: tool/apk_cert.sh app.apk
set -euo pipefail
apk="$1"
signer=$(ls -d "${ANDROID_HOME:-$ANDROID_SDK_ROOT}"/build-tools/*/apksigner | sort -V | tail -1)
report=$("$signer" verify --verbose --print-certs "$apk")
echo "$report" >&2
# "Signer #1 certificate SHA-256 digest: ..." or, with v3 signer blocks,
# "Signer (minSdkVersion=..., maxSdkVersion=...) certificate SHA-256 digest: ...".
digest=$(echo "$report" | grep -m1 -E 'certificate SHA-256 digest:' |
  sed -E 's/.*SHA-256 digest: *//' | tr -d ': \r' | tr 'A-F' 'a-f' || true)
if [ -z "$digest" ]; then
  echo "apk_cert.sh: no certificate SHA-256 digest in apksigner's report" >&2
  exit 1
fi
echo "$digest"
