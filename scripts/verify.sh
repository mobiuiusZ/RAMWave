#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
archive="MemoryBar-$version-universal.zip"
cd dist
shasum -a 256 -c "$archive.sha256"
check=$(mktemp -d "${TMPDIR:-/tmp}/MemoryBar-check.XXXXXXXX")
ditto -xk "$archive" "$check"
app="$check/MemoryBar.app"
binary="$app/Contents/MacOS/MemoryBar"
test -x "$binary"
lipo "$binary" -verify_arch arm64 x86_64
codesign --verify --strict --verbose "$app"
cmp "$app/Contents/Resources/MemoryBar.icns" ../Resources/MemoryBar.icns
cmp "$app/Contents/Info.plist" ../Resources/Info.plist
if strings -a "$binary" | grep -E '/Users/[^/]+/' >/dev/null; then
    echo "Local user path found in executable." >&2
    exit 1
fi
printf 'Verified MemoryBar %s (%s)\n' "$version" "$(lipo -archs "$binary")"
