// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Owlmighty",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Owlmighty", targets: ["Owlmighty"]),
    ],
    targets: [
        .target(name: "OwlmightyCore"),
        // scripts/build.sh compiles the app in Swift 5 mode as well; the AppKit layer relies on
        // main-thread-only globals (the hot key table, the overlay window) that Swift 6 would reject.
        .executableTarget(
            name: "Owlmighty", dependencies: ["OwlmightyCore"],
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "OwlmightyCoreTests", dependencies: ["OwlmightyCore"]),
    ]
)
