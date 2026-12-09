// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RawStoneKit",
    platforms: [.iOS("27.0"), .macOS("15.0")],
    products: [
        .library(name: "RawStoneKit", targets: ["RawStoneKit"]),
    ],
    targets: [
        .target(name: "RawStoneKit"),
        .testTarget(name: "RawStoneKitTests", dependencies: ["RawStoneKit"]),
    ]
)
