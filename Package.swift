// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MemoryBar",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "MemoryCore"),
        .executableTarget(name: "MemoryBar", dependencies: ["MemoryCore"]),
        .testTarget(name: "MemoryCoreTests", dependencies: ["MemoryCore"])
    ]
)
