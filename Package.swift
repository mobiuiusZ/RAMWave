// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RAMWave",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "MemoryCore"),
        .executableTarget(name: "RAMWave", dependencies: ["MemoryCore"]),
        .testTarget(name: "MemoryCoreTests", dependencies: ["MemoryCore"])
    ]
)
