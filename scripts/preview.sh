#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build --target MemoryCore
bin=$(swift build --show-bin-path)
mkdir -p .build/previews
swiftc -parse-as-library -swift-version 6 -I "$bin/Modules" \
    "$bin"/MemoryCore.build/*.swift.o Sources/MemoryBar/{Monitor,Panel,Trend,SettingsPane}.swift \
    Tools/Preview.swift -o .build/previews/Preview
.build/previews/Preview
