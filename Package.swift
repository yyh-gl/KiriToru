// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KiriToru",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "KiriToru", targets: ["KiriToru"]),
    ],
    targets: [
        .target(name: "KiriToruCore"),
        // scripts/build.sh compiles the app in Swift 5 mode as well; the AppKit layer relies on
        // main-thread-only globals (the hot key table, the overlay window) that Swift 6 would reject.
        .executableTarget(
            name: "KiriToru", dependencies: ["KiriToruCore"],
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "KiriToruCoreTests", dependencies: ["KiriToruCore"]),
    ]
)
