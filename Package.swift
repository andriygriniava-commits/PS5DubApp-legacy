// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PS5DubApp",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "PS5DubApp",
            targets: ["PS5DubApp"]
        ),
    ],
    targets: [
        .target(
            name: "PS5DubApp",
            path: "Sources"
        ),
    ]
)
