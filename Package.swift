// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Yi",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "XiangqiCore", targets: ["XiangqiCore"])
    ],
    targets: [
        .target(name: "XiangqiCore"),
        .testTarget(name: "XiangqiCoreTests", dependencies: ["XiangqiCore"])
    ]
)
