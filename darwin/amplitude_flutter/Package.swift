// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to
// build this package.

import PackageDescription

let package = Package(
    name: "amplitude_flutter",
    platforms: [
        .iOS("13.0"),
        .macOS("10.15"),
    ],
    products: [
        .library(
            name: "amplitude-flutter",
            targets: ["amplitude_flutter"]
        )
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        .package(
            url: "https://github.com/BambooAIOrg/Amplitude-Swift.git",
            exact: "1.18.8-bamboo.1"
        ),
    ],
    targets: [
        .target(
            name: "amplitude_flutter",
            dependencies: [
                .product(
                    name: "FlutterFramework",
                    package: "FlutterFramework"
                ),
                .product(
                    name: "AmplitudeSwift",
                    package: "Amplitude-Swift"
                ),
            ]
        )
    ]
)
