// swift-tools-version: 6.3

import PackageDescription

let swiftSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .treatAllWarnings(as: .error),
]

let package = Package(
    name: "ProcessDisplayName",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .library(
            name: "ProcessDisplayName",
            targets: ["ProcessDisplayName"]
        ),
    ],
    targets: [
        .target(
            name: "ProcessDisplayName",
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "ProcessDisplayNameTests",
            dependencies: ["ProcessDisplayName"],
            swiftSettings: swiftSettings
        ),
    ],
    swiftLanguageModes: [.v6]
)
