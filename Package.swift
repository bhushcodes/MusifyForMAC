// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Musify",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "MusifyCore",
            targets: ["MusifyCore"]
        ),
        .executable(
            name: "Musify",
            targets: ["Musify"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift.git", from: "7.0.0"),
    ],
    targets: [
        .target(
            name: "MusifyCore",
            dependencies: [
                .product(name: "GRDB", package: "GRDB.swift"),
            ],
            path: "Sources/MusifyCore",
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        ),
        .executableTarget(
            name: "Musify",
            dependencies: ["MusifyCore"],
            path: "Sources/Musify",
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        ),
        .testTarget(
            name: "MusifyTests",
            dependencies: ["MusifyCore"],
            path: "Tests/MusifyTests",
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        ),
    ]
)
