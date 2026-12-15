#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
./build-app.sh
app=dist/MemoryBar.app
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
archive="MemoryBar-$version-universal.zip"
stage=$(mktemp -d "${TMPDIR:-/tmp}/MemoryBar-release.XXXXXXXX")
ditto --norsrc "$app" "$stage/MemoryBar.app"
cd "$stage"
codesign --verify --strict MemoryBar.app
ditto -ck --norsrc --keepParent MemoryBar.app "$archive"
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    : "${DEVELOPER_ID_APPLICATION:?Developer ID required for notarization}"
    xcrun notarytool submit "$archive" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple MemoryBar.app
    xcrun stapler validate MemoryBar.app
    spctl --assess --type execute --verbose MemoryBar.app
    ditto -ck --keepParent --sequesterRsrc MemoryBar.app "stapled.zip"
    mv stapled.zip "$archive"
fi
unzip -tq "$archive"
shasum -a 256 "$archive" > "$archive.sha256"
shasum -a 256 -c "$archive.sha256"
cp "$archive" "$archive.sha256" "$OLDPWD/dist/"
printf 'Package: dist/%s\n' "$archive"
