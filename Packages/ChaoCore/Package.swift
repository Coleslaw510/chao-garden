// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ChaoCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [
        .library(name: "ChaoCore", targets: ["ChaoCore"])
    ],
    targets: [
        .target(name: "ChaoCore", path: "Sources/ChaoCore"),
        .testTarget(name: "ChaoCoreTests", dependencies: ["ChaoCore"], path: "Tests/ChaoCoreTests")
    ]
)
