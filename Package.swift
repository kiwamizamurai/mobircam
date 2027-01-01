// swift-tools-version:5.9
import PackageDescription

let strict: [SwiftSetting] = [.enableExperimentalFeature("StrictConcurrency")]

let package = Package(
    name: "mobircam",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "MobirKit", swiftSettings: strict),
        .executableTarget(name: "mobircam", dependencies: ["MobirKit"], swiftSettings: strict),
        .testTarget(name: "MobirKitTests", dependencies: ["MobirKit"], swiftSettings: strict),
    ]
)
