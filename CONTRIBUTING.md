# Contributing

Build with Swift 6 on macOS. Run `swift test` and `./build-app.sh`. Use `open dist/MemoryBar.app` to exercise the real bundle and its icon. Quit any installed copy first. Avoid enabling login for a temporary build.

- **MemoryCore** contains measurements, history, display formats and preference serialization.
- **MemoryBar** owns the AppKit status item, SwiftUI views, timer and login settings.
- **Tools/Preview.swift** renders the same views using fictional readings. Run `./scripts/preview.sh` in a logged-in graphical session and review `.build/previews/`. Copy the relevant images into Screenshots after UI changes.

For a bug report, include the macOS version, architecture, MemoryBar version and minimal reproduction. Remove personal process names, home paths and logs from public examples. For security-sensitive reports, use private vulnerability reporting if the repository owner has enabled it.

Please keep new sampling work bounded, test changed measurements, and include English and Simplified Chinese strings for user-visible changes. Keep process scans limited to the visible process tab. Document any new permissions or dependencies before adding them.
