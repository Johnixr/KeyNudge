// swift-tools-version: 5.9
import PackageDescription

// KeyNudgeCore holds every testable piece (models, formatters, state, views).
// The executable target is a thin @main shell so that `swift test` can import
// the code without linking a second main().
let package = Package(
    name: "KeyNudge",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "KeyNudgeCore", targets: ["KeyNudgeCore"])
    ],
    targets: [
        .target(
            name: "KeyNudgeCore",
            path: "Sources/KeyNudgeCore"
        ),
        .executableTarget(
            name: "KeyNudge",
            dependencies: ["KeyNudgeCore"],
            path: "Sources/KeyNudge"
        ),
        .testTarget(
            name: "KeyNudgeTests",
            dependencies: ["KeyNudgeCore"],
            path: "Tests/KeyNudgeTests"
        ),
    ]
)
