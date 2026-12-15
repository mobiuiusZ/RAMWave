#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"
mkdir -p dist
stage=$(mktemp -d "${TMPDIR:-/tmp}/MemoryBar.XXXXXXXX")
app="$stage/MemoryBar.app"
contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"
cp Resources/Info.plist "$contents/Info.plist"
cp Resources/MemoryBar.icns "$contents/Resources/"
plutil -lint "$contents/Info.plist"

# Build each slice independently so that the same script works with SwiftPM and Command Line Tools.
slices=()
for arch in arm64 x86_64; do
    options=(-c release --triple "$arch-apple-macosx13.0")
    swift build "${options[@]}" --product MemoryBar
    bin=$(swift build "${options[@]}" --show-bin-path)
    cp "$bin/MemoryBar" "$stage/$arch"
    strip -S -x "$stage/$arch"
    slices+=("$stage/$arch")
done
binary="$contents/MacOS/MemoryBar"
lipo -create "${slices[@]}" -output "$binary"
lipo "$binary" -verify_arch arm64 x86_64
chmod +x "$binary"
xattr -cr "$app"
if [[ -n "${DEVELOPER_ID_APPLICATION:-}" ]]; then
    codesign --force --options runtime --timestamp --sign "$DEVELOPER_ID_APPLICATION" "$app"
else
    codesign --force --options runtime --sign - "$app"
fi
codesign --verify --strict --verbose "$app"

# Stage a complete, verified bundle before moving the previous build aside.
if [[ -e dist/MemoryBar.app ]]; then
    mv dist/MemoryBar.app "$stage/Previous.app"
fi
if ! mv "$app" dist/MemoryBar.app; then
    if [[ -e "$stage/Previous.app" ]]; then mv "$stage/Previous.app" dist/MemoryBar.app; fi
    exit 1
fi
printf 'Built %s/dist/MemoryBar.app\n' "$root"
