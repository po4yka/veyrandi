// swift-tools-version: 6.4
import PackageDescription

let swiftSettings: [SwiftSetting] = [
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("InternalImportsByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("ImmutableWeakCaptures"),
]

let package = Package(
    name: "Veyrandi",
    defaultLocalization: "en",
    platforms: [.iOS(.v27), .macOS(.v26), .watchOS(.v26)],
    products: [
        .library(name: "VeyrandiCore", targets: ["VeyrandiCore"]),
        .library(name: "VeyrandiPresentation", targets: ["VeyrandiPresentation"]),
        .library(name: "VeyrandiUI", targets: ["VeyrandiUI"]),
        .library(name: "VeyrandiApplication", targets: ["VeyrandiApplication"]),
        .library(name: "VeyrandiIntegrations", targets: ["VeyrandiIntegrations"]),
        .library(name: "VeyrandiPersistence", targets: ["VeyrandiPersistence"]),
        .executable(name: "veyrandi", targets: ["VeyrandiCLI"]),
    ],
    targets: [
        .target(name: "VeyrandiCore", swiftSettings: swiftSettings),
        .target(
            name: "VeyrandiApplication",
            dependencies: ["VeyrandiCore"],
            resources: [.process("Resources")],
            swiftSettings: swiftSettings
        ),
        .target(
            name: "VeyrandiPersistence",
            dependencies: ["VeyrandiApplication", "VeyrandiCore"],
            swiftSettings: swiftSettings
        ),
        .target(
            name: "VeyrandiIntegrations",
            dependencies: ["VeyrandiApplication", "VeyrandiCore"],
            swiftSettings: swiftSettings
        ),
        .target(
            name: "VeyrandiPresentation",
            dependencies: ["VeyrandiCore", "VeyrandiApplication"],
            resources: [.process("Resources")],
            swiftSettings: swiftSettings
        ),
        .target(
            name: "VeyrandiUI",
            dependencies: ["VeyrandiCore", "VeyrandiApplication", "VeyrandiPresentation"],
            resources: [.process("Resources")],
            swiftSettings: swiftSettings
        ),
        .executableTarget(
            name: "VeyrandiCLI",
            dependencies: ["VeyrandiCore", "VeyrandiApplication", "VeyrandiPersistence"],
            swiftSettings: swiftSettings
        ),
        .testTarget(name: "VeyrandiCoreTests", dependencies: ["VeyrandiCore"], swiftSettings: swiftSettings),
        .testTarget(
            name: "VeyrandiCLITests",
            dependencies: ["VeyrandiCLI", "VeyrandiApplication", "VeyrandiCore", "VeyrandiPersistence"],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "VeyrandiMotionTests",
            dependencies: ["VeyrandiApplication", "VeyrandiCore", "VeyrandiPresentation", "VeyrandiUI"],
            swiftSettings: swiftSettings),
        .testTarget(
            name: "VeyrandiTypographyTests", dependencies: ["VeyrandiPresentation"], swiftSettings: swiftSettings),
        .testTarget(
            name: "VeyrandiCardTests",
            dependencies: ["VeyrandiApplication", "VeyrandiCore", "VeyrandiPresentation", "VeyrandiUI"],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "VeyrandiShellTests",
            dependencies: [
                "VeyrandiCore", "VeyrandiApplication", "VeyrandiIntegrations", "VeyrandiPresentation", "VeyrandiUI",
                "VeyrandiPersistence",
            ],
            swiftSettings: swiftSettings),
        .testTarget(
            name: "VeyrandiApplicationTests",
            dependencies: ["VeyrandiCore", "VeyrandiIntegrations", "VeyrandiPersistence", "VeyrandiApplication"],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "VeyrandiIntegrationsTests",
            dependencies: [
                "VeyrandiCore", "VeyrandiIntegrations", "VeyrandiApplication", "VeyrandiPersistence",
                "VeyrandiPresentation", "VeyrandiUI",
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "VeyrandiPersistenceTests",
            dependencies: ["VeyrandiPersistence", "VeyrandiApplication", "VeyrandiCore"],
            swiftSettings: swiftSettings
        ),
    ],
    swiftLanguageModes: [.v6]
)
