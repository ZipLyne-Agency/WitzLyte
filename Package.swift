// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "WitzLyte",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.9.4")
    ],
    targets: [
        .executableTarget(
            name: "WitzLyte",
            dependencies: [
                .product(name: "Sparkle", package: "Sparkle")
            ],
            path: "Sources/WitzLyte"
        ),
        .testTarget(
            name: "WitzLyteTests",
            dependencies: ["WitzLyte"],
            path: "Tests/WitzLyteTests"
        )
    ]
)
