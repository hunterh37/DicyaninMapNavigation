// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DicyaninMapNavigation",
    platforms: [
        .visionOS(.v2),
        .iOS(.v18),
        .macOS(.v15)
    ],
    products: [
        .library(
            name: "DicyaninMapNavigation",
            targets: ["DicyaninMapNavigation"]
        )
    ],
    targets: [
        .target(
            name: "DicyaninMapNavigation"
        ),
        .testTarget(
            name: "DicyaninMapNavigationTests",
            dependencies: ["DicyaninMapNavigation"]
        )
    ]
)
