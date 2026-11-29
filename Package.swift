// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Ledgelings",
    platforms: [.macOS(.v26)],
    targets: [
        // Pure logic: no AppKit, no window. Everything worth unit-testing lives here.
        .target(name: "LedgelingsCore", exclude: ["l10n"]),
        .executableTarget(
            name: "Ledgelings",
            dependencies: ["LedgelingsCore"],
            resources: [.copy("Resources/sprites")]
        ),
        .testTarget(name: "LedgelingsCoreTests", dependencies: ["LedgelingsCore"]),
        // Loaded with the app's tests: no window a test opens shows on a real monitor (OffScreen.swift).
        .target(name: "OffScreenGuard", path: "Tests/OffScreenGuard"),
        .testTarget(name: "LedgelingsTests", dependencies: ["Ledgelings", "OffScreenGuard"]),
    ]
)
