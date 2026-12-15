#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
./build-app.sh
app=dist/RAMWave.app
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
archive="RAMWave-$version-universal.zip"
stage=$(mktemp -d "${TMPDIR:-/tmp}/RAMWave-release.XXXXXXXX")
ditto --norsrc "$app" "$stage/RAMWave.app"
cd "$stage"
codesign --verify --strict RAMWave.app
ditto -ck --norsrc --keepParent RAMWave.app "$archive"
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    : "${DEVELOPER_ID_APPLICATION:?Developer ID required for notarization}"
    xcrun notarytool submit "$archive" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple RAMWave.app
    xcrun stapler validate RAMWave.app
    spctl --assess --type execute --verbose RAMWave.app
    ditto -ck --keepParent --sequesterRsrc RAMWave.app "stapled.zip"
    mv stapled.zip "$archive"
fi
unzip -tq "$archive"
shasum -a 256 "$archive" > "$archive.sha256"
shasum -a 256 -c "$archive.sha256"
cp "$archive" "$archive.sha256" "$OLDPWD/dist/"
printf 'Package: dist/%s\n' "$archive"
