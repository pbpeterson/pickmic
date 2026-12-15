// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Pickmic",
    // Portuguese (Brazil) is the source language of the app texts.
    defaultLocalization: "pt-BR",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "Pickmic", targets: ["PickmicApp"]),
        // Libraries are exposed so tools outside this package (for example a preview renderer) can reuse them.
        .library(name: "PickmicCore", targets: ["PickmicCore"]),
        .library(name: "PickmicL10n", targets: ["PickmicL10n"]),
        .library(name: "PickmicDesign", targets: ["PickmicDesign"]),
        .library(name: "PickmicAppKit", targets: ["PickmicAppKit"]),
    ],
    dependencies: [
        // Auto-update. Only the app target links it, so the libraries and their tests stay free of it.
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.11.0"),
    ],
    targets: [
        // Pure logic: models, CoreAudio, priority policy, switch engine, settings. No UI.
        .target(name: "PickmicCore"),
        // All user-visible texts and their translations (one .lproj folder per language).
        .target(name: "PickmicL10n", resources: [.process("Resources")]),
        // Design system from Figma: tokens and SwiftUI components. No business logic.
        .target(name: "PickmicDesign", dependencies: ["PickmicL10n"]),
        // View models, views, system services. Testable library.
        .target(name: "PickmicAppKit", dependencies: ["PickmicCore", "PickmicDesign", "PickmicL10n"]),
        // Thin @main entry point. Also owns the Sparkle updater.
        .executableTarget(
            name: "PickmicApp",
            dependencies: [
                "PickmicAppKit",
                .product(name: "Sparkle", package: "Sparkle"),
            ],
            // The app bundle keeps frameworks in Contents/Frameworks. SwiftPM only adds @loader_path.
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .testTarget(name: "PickmicCoreTests", dependencies: ["PickmicCore"]),
        .testTarget(name: "PickmicL10nTests", dependencies: ["PickmicL10n"]),
        .testTarget(name: "PickmicDesignTests", dependencies: ["PickmicDesign", "PickmicL10n"]),
        .testTarget(name: "PickmicAppKitTests", dependencies: ["PickmicAppKit", "PickmicCore", "PickmicDesign", "PickmicL10n"]),
    ]
)
