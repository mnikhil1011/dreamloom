#!/usr/bin/env bash
# Checks pubspec.yaml's version against the release rules in ROADMAP.md:
#   versionCode = major*10000 + minor*100 + patch
# and, given a tag (v1.2.3), that the tag matches the version name.
# Usage: tool/check_version.sh [tag]
set -euo pipefail
cd "$(dirname "$0")/.."
line=$(grep -E '^version: ' pubspec.yaml | head -1)
version=${line#version: }
name=${version%%+*}
code=${version#*+}
IFS=. read -r major minor patch <<< "$name"
expected=$((major * 10000 + minor * 100 + patch))
if [ "$code" != "$expected" ]; then
  echo "versionCode $code should be $expected for $name (major*10000+minor*100+patch)" >&2
  exit 1
fi
if [ $# -ge 1 ] && [ -n "$1" ]; then
  tag=${1#refs/tags/}
  if [ "$tag" != "v$name" ]; then
    echo "Tag $tag does not match pubspec version $name" >&2
    exit 1
  fi
fi
echo "version $name ($code) ok"
