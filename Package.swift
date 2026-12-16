// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ShotKit",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "ShotKit", targets: ["ShotKit"]),
    ],
    targets: [
        .target(name: "ShotKitCore"),
        .executableTarget(name: "ShotKit", dependencies: ["ShotKitCore"]),
        .testTarget(name: "ShotKitCoreTests", dependencies: ["ShotKitCore"]),
    ]
)
