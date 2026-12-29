// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "pomo",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "PomoKit", targets: ["PomoKit"]),
        .executable(name: "pomo", targets: ["Pomo"]),
    ],
    targets: [
        // Every rule lives here, free of any window code, so `swift test` can reach all of it.
        .target(name: "PomoKit"),
        // Swift 5 mode: AppKit's delegates and global state fight Swift 6 isolation, and strict checking
        // pays off in the library, which is the part with logic in it.
        .executableTarget(
            name: "Pomo",
            dependencies: ["PomoKit"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(name: "PomoKitTests", dependencies: ["PomoKit"]),
    ]
)
