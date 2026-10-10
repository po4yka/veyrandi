// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Veyrandi",
    defaultLocalization: "en",
    platforms: [.iOS(.v26), .macOS(.v26), .watchOS(.v26)],
    products: [
        .library(name: "VeyrandiCore", targets: ["VeyrandiCore"]),
        .library(name: "VeyrandiUI", targets: ["VeyrandiUI"]),
        .library(name: "VeyrandiApplication", targets: ["VeyrandiApplication"]),
        .library(name: "VeyrandiIntegrations", targets: ["VeyrandiIntegrations"]),
    ],
    targets: [
        .target(name: "VeyrandiCore"),
        .target(name: "VeyrandiApplication", dependencies: ["VeyrandiCore"]),
        .target(name: "VeyrandiIntegrations", dependencies: ["VeyrandiApplication", "VeyrandiCore"]),
        .target(
            name: "VeyrandiUI",
            dependencies: ["VeyrandiCore"],
            resources: [.process("Resources")]
        ),
        .testTarget(name: "VeyrandiCoreTests", dependencies: ["VeyrandiCore"]),
        .testTarget(name: "VeyrandiMotionTests", dependencies: ["VeyrandiUI"]),
        .testTarget(name: "VeyrandiTypographyTests", dependencies: ["VeyrandiUI"]),
        .testTarget(name: "VeyrandiCardTests", dependencies: ["VeyrandiCore", "VeyrandiUI"]),
        .testTarget(name: "VeyrandiShellTests", dependencies: ["VeyrandiUI"]),
        .testTarget(name: "VeyrandiApplicationTests", dependencies: ["VeyrandiApplication"]),
        .testTarget(name: "VeyrandiIntegrationsTests", dependencies: ["VeyrandiIntegrations"]),
    ],
    swiftLanguageModes: [.v6]
)
