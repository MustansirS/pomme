// swift-tools-version: 6.0
import PackageDescription

// The rules of the app: no screens, no storage framework, no blocking method.
let package = Package(
    name: "FrenchGateCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "FrenchGateCore", targets: ["FrenchGateCore"]),
        // Small enough for the widget, which must not carry the whole course.
        .library(name: "WordDeck", targets: ["WordDeck"]),
    ],
    targets: [
        .target(name: "WordDeck"),
        .target(name: "FrenchGateCore", dependencies: ["WordDeck"], resources: [.process("Resources")]),
        .testTarget(name: "FrenchGateCoreTests", dependencies: ["FrenchGateCore", "WordDeck"]),
    ]
)
