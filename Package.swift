// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Harry",
    platforms: [.macOS("15.0")],
    targets: [
        .target(name: "HarryCore"),
        .executableTarget(name: "Harry", dependencies: ["HarryCore"]),
        .testTarget(name: "HarryCoreTests", dependencies: ["HarryCore"]),
    ]
)
