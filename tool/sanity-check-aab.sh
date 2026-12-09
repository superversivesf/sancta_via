#!/usr/bin/env bash
# Sanity checks before fastlane upload (release-build artifacts only).
# Usage: ./sanity-check-aab.sh <path-to-app-release.aab> <expected-package> <expected-versionName> <expected-versionCode>
set -euo pipefail
SDK="$HOME/Library/Android/sdk/build-tools/36.0.0"
aab="$1"; pkg="$2"; vname="$3"; vcode="$4"

echo "--- $(basename "$aab")"
"$SDK/apksigner" verify --print-certs "$aab" 2>/dev/null | head -n 2
badging=$("$SDK/aapt2" dump badging "$aab")
echo "$badging" | grep -E "^package:" | head -n 1
echo "$badging" | grep -E "^application-label:" | head -n 1
got_pkg=$(echo "$badging" | grep -oE "package: name='[^']+'" | sed 's/package: name=//')
got_ver=$(echo "$badging" | grep -oE "versionCode='[0-9]+' versionName='[^']+'" | head -n 1)
[ "$got_pkg" = "'$pkg'" ] && echo "pkg OK" || echo "PKG MISMATCH: $got_pkg vs $pkg"
echo "$got_ver" | grep -q "versionName='$vname'" && echo "versionName OK" || echo "VERSION NAME MISMATCH: $got_ver vs $vname"
echo "$got_ver" | grep -q "versionCode='$vcode'" && echo "versionCode OK" || echo "versionCode: $got_ver (expected $vcode)"
