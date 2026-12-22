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
        .library(name: "VeyrandiMCP", targets: ["VeyrandiMCP"]),
        .executable(name: "veyrandi", targets: ["VeyrandiCLI"]),
    ],
    dependencies: [
        .package(url: "https://github.com/modelcontextprotocol/swift-sdk.git", exact: "1.0.0")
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
        .target(
            name: "VeyrandiMCP",
            dependencies: [
                "VeyrandiApplication", "VeyrandiPersistence", .product(name: "MCP", package: "swift-sdk"),
            ],
            swiftSettings: swiftSettings
        ),
        .executableTarget(
            name: "VeyrandiCLI",
            dependencies: ["VeyrandiCore", "VeyrandiApplication", "VeyrandiMCP", "VeyrandiPersistence"],
            swiftSettings: swiftSettings
        ),
        .testTarget(name: "VeyrandiCoreTests", dependencies: ["VeyrandiCore"], swiftSettings: swiftSettings),
        .testTarget(
            name: "VeyrandiCLITests",
            dependencies: [
                "VeyrandiCLI", "VeyrandiApplication", "VeyrandiCore", "VeyrandiMCP", "VeyrandiPersistence",
            ],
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
                "VeyrandiCore", "VeyrandiIntegrations", "VeyrandiApplication", "VeyrandiMCP", "VeyrandiPersistence",
                "VeyrandiPresentation", "VeyrandiUI",
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "VeyrandiPersistenceTests",
            dependencies: ["VeyrandiMCP", "VeyrandiPersistence", "VeyrandiApplication", "VeyrandiCore"],
            swiftSettings: swiftSettings
        ),
    ],
    swiftLanguageModes: [.v6]
)

#if os(Linux)
    package.products = []
    package.dependencies = []
    package.targets.removeAll { !["VeyrandiCore", "VeyrandiCoreTests"].contains($0.name) }
#endif

let gateProof1 = 1

let gateProof2 = 2

let gateProof3 = 3
