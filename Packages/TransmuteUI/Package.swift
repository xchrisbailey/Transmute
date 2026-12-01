// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TransmuteUI",
    platforms: [.iOS("27.0"), .watchOS("27.0"), .macOS("27.0")],
    products: [
        .library(name: "TransmuteUI", targets: ["TransmuteUI"]),
        .library(name: "TransmutePlanUI", targets: ["TransmutePlanUI"]),
        .library(name: "TransmuteLogUI", targets: ["TransmuteLogUI"]),
        .library(name: "TransmuteSettingsUI", targets: ["TransmuteSettingsUI"]),
    ],
    dependencies: [
        .package(path: "../TransmuteCore"),
        .package(path: "../TransmuteIntelligence"),
        // Bedrock PR #4 (watchOS, reward colours, hero, numeric styles, monoOnly, watch text sizes). Moves to a
        // commit on Bedrock's main before this reaches Transmute's main.
        .package(
            url: "https://github.com/xchrisbailey/bedrock", revision: "b1905315780c91fc30381c0bcd17eb06a71c5abb"),
    ],
    targets: [
        .target(
            name: "TransmuteUI",
            dependencies: ["TransmuteCore", .product(name: "Bedrock", package: "bedrock")]),
        .target(
            name: "TransmutePlanUI",
            dependencies: ["TransmuteUI", "TransmuteCore", "TransmuteIntelligence"]),
        .target(
            name: "TransmuteLogUI",
            dependencies: ["TransmuteUI", "TransmutePlanUI", "TransmuteCore", "TransmuteIntelligence"]),
        .target(
            name: "TransmuteSettingsUI",
            dependencies: [
                "TransmuteUI", "TransmutePlanUI", "TransmuteLogUI", "TransmuteCore", "TransmuteIntelligence",
            ]),
        .testTarget(
            name: "TransmuteUITests",
            dependencies: ["TransmuteUI", .product(name: "TransmuteTestSupport", package: "TransmuteCore")]),
        .testTarget(
            name: "TransmutePlanUITests",
            dependencies: ["TransmutePlanUI", .product(name: "TransmuteTestSupport", package: "TransmuteCore")]),
        .testTarget(
            name: "TransmuteLogUITests",
            dependencies: ["TransmuteLogUI", .product(name: "TransmuteTestSupport", package: "TransmuteCore")]),
        .testTarget(
            name: "TransmuteSettingsUITests",
            dependencies: ["TransmuteSettingsUI", .product(name: "TransmuteTestSupport", package: "TransmuteCore")]),
    ]
)
