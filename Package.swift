// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "CostOfLive",
    platforms: [.iOS(.v26), .macOS(.v26), .watchOS(.v26)],
    products: [
        .library(name: "CostOfLiveCore", targets: ["CostOfLiveCore"]),
        .library(name: "CostOfLiveUI", targets: ["CostOfLiveUI"]),
    ],
    targets: [
        .target(name: "CostOfLiveCore"),
        .target(name: "CostOfLiveUI", dependencies: ["CostOfLiveCore"]),
        .testTarget(name: "CostOfLiveCoreTests", dependencies: ["CostOfLiveCore"]),
    ],
    swiftLanguageModes: [.v6]
)
