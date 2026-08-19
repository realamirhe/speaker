// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Speak",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "SpeakCore", targets: ["SpeakCore"]),
        .executable(name: "speak", targets: ["speak"])
    ],
    dependencies: [
        .package(
            url: "https://github.com/swiftlang/swift-markdown.git",
            from: "0.6.0"
        )
    ],
    targets: [
        .target(
            name: "SpeakCore",
            dependencies: [
                .product(name: "Markdown", package: "swift-markdown")
            ]
        ),
        .executableTarget(
            name: "speak",
            dependencies: ["SpeakCore"]
        ),
        .testTarget(
            name: "SpeakCoreTests",
            dependencies: ["SpeakCore"]
        )
    ]
)
