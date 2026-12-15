// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "OnLaunch-iOS-Client",
    platforms: [
        .iOS(.v15),
        .macOS(.v12),
        .tvOS(.v15),
        .visionOS(.v1),
    ],
    products: [
        .library(name: "OnLaunch", targets: ["OnLaunch"])
    ],
    targets: [
        .target(name: "OnLaunch"),
        .testTarget(name: "OnLaunchTests", dependencies: ["OnLaunch"]),
    ]
)
