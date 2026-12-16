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
        // scripts/build.sh compiles the app in Swift 5 mode as well; the AppKit layer relies on
        // main-thread-only globals (the hot key table, the overlay window) that Swift 6 would reject.
        .executableTarget(
            name: "ShotKit", dependencies: ["ShotKitCore"],
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "ShotKitCoreTests", dependencies: ["ShotKitCore"]),
    ]
)
