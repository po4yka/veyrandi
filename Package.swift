// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "CostOfLife",
    platforms: [.iOS(.v26), .macOS(.v26), .watchOS(.v26)],
    products: [
        .library(name: "CostOfLifeCore", targets: ["CostOfLifeCore"]),
        .library(name: "CostOfLifeUI", targets: ["CostOfLifeUI"]),
        .library(name: "CostOfLifeApplication", targets: ["CostOfLifeApplication"]),
        .library(name: "CostOfLifeIntegrations", targets: ["CostOfLifeIntegrations"]),
    ],
    targets: [
        .target(name: "CostOfLifeCore"),
        .target(name: "CostOfLifeApplication", dependencies: ["CostOfLifeCore"]),
        .target(name: "CostOfLifeIntegrations", dependencies: ["CostOfLifeApplication", "CostOfLifeCore"]),
        .target(
            name: "CostOfLifeUI",
            dependencies: ["CostOfLifeCore"],
            resources: [.process("Resources")]
        ),
        .testTarget(name: "CostOfLifeCoreTests", dependencies: ["CostOfLifeCore"]),
        .testTarget(name: "CostOfLifeTypographyTests", dependencies: ["CostOfLifeUI"]),
        .testTarget(name: "CostOfLifeApplicationTests", dependencies: ["CostOfLifeApplication"]),
        .testTarget(name: "CostOfLifeIntegrationsTests", dependencies: ["CostOfLifeIntegrations"]),
    ],
    swiftLanguageModes: [.v6]
)
