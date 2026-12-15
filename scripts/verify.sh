#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
archive="RAMWave-$version-universal.zip"
cd dist
shasum -a 256 -c "$archive.sha256"
check=$(mktemp -d "${TMPDIR:-/tmp}/RAMWave-check.XXXXXXXX")
ditto -xk "$archive" "$check"
app="$check/RAMWave.app"
binary="$app/Contents/MacOS/RAMWave"
test -x "$binary"
lipo "$binary" -verify_arch arm64 x86_64
codesign --verify --strict --verbose "$app"
cmp "$app/Contents/Resources/RAMWave.icns" ../Resources/RAMWave.icns
cmp "$app/Contents/Info.plist" ../Resources/Info.plist
if strings -a "$binary" | grep -E '/Users/[^/]+/' >/dev/null; then
    echo "Local user path found in executable." >&2
    exit 1
fi
printf 'Verified RAMWave %s (%s)\n' "$version" "$(lipo -archs "$binary")"
