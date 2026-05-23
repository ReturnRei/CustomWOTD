// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "CustomWOTD",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
    ],
    products: [
        .library(name: "WordOfTheDayKit", targets: ["WordOfTheDayKit"]),
        .executable(name: "wotd-build", targets: ["WordOfTheDayCLI"]),
    ],
    targets: [
        .target(
            name: "WordOfTheDayKit",
            path: "Sources/WordOfTheDayKit"
        ),
        .executableTarget(
            name: "WordOfTheDayCLI",
            dependencies: ["WordOfTheDayKit"],
            path: "Sources/WordOfTheDayCLI"
        ),
        .testTarget(
            name: "WordOfTheDayKitTests",
            dependencies: ["WordOfTheDayKit"],
            path: "Tests/WordOfTheDayKitTests"
        ),
    ]
)
