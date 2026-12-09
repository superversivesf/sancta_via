#!/usr/bin/env bash
# Artifact sanity checks for release AABs, using bundletool + apksigner.
# Usage: sanity-one.sh <aab-path> <expected-pkg> <expected-versionName> <expected-versionCode>
set -euo pipefail
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export PATH="$JAVA_HOME/bin:$PATH"
BT=/private/var/folders/sb/f0trz1z14mx_sb0m8qy2q05c0000gn/T/opencode/bundletool.jar
aab="$1"; pkg="$2"; vname="$3"; vcode="$4"
out=/private/var/folders/sb/f0trz1z14mx_sb0m8qy2q05c0000gn/T/opencode

echo "--- $(basename "$aab")"
man=$(java -jar "$BT" dump manifest --bundle="$aab" 2>/dev/null)
got_pkg=$(echo "$man" | grep -oE 'package="[^"]+"' | head -n1 | sed 's/package="//; s/"//')
got_vc=$(echo "$man" | grep -oE 'android:versionCode="[0-9]+"' | head -n1 | grep -oE '[0-9]+')
got_vn=$(echo "$man" | grep -oE 'android:versionName="[^"]+"' | head -n1 | sed 's/android:versionName="//; s/"//')

echo "pkg=$got_pkg versionCode=$got_vc versionName=$got_vn"
[ "$got_pkg" = "$pkg" ] && echo "  ✓ package" || echo "  ✗ PKG MISMATCH (expected $pkg)"
[ "$got_vn" = "$vname" ] && echo "  ✓ versionName" || echo "  ✗ VERSION NAME MISMATCH (expected $vname)"
[ "$got_vc" = "$vcode" ] && echo "  ✓ versionCode" || echo "  ✗ VERSION CODE MISMATCH (expected $vcode)"

# Universal APK for signature inspection + device sanity (if requested)
ksapk="$out/$(basename "$aab" .aab)-universal.apk"
[ -f "$ksapk" ] || java -jar "$BT" build-apks \
  --bundle="$aab" --output="$ksapk" \
  --mode=universal --overwrite 2>/dev/null
# unzip the universal apk out of the apks (zip)
if [ -f "$ksapk" ]; then
  unzipped="$out/$(basename "$aab" .aab)-universal.apk"
  (cd "$out" && unzip -o "$(basename "$ksapk")" universal.apk >/dev/null 2>&1 || unzip -o "$(basename "$ksapk")" splits/universal.apk >/dev/null 2>&1)
  if [ -f "$out/universal.apk" ]; then
    mv -f "$out/universal.apk" "$unzipped" 2>/dev/null || true
  elif [ -f "$out/splits/universal.apk" ]; then
    mv -f "$out/splits/universal.apk" "$unzipped"
  fi
  if [ -f "$unzipped" ]; then
    echo "  signature:"
    ~/Library/Android/sdk/build-tools/36.0.0/apksigner verify --print-certs "$unzipped" 2>/dev/null | grep -E "SHA-256|SHA-1" | head -n 2 | sed 's/^/    /'
  fi
fi
