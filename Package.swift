// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Yi",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "XiangqiCore", targets: ["XiangqiCore"]),
        .library(name: "XiangqiEngine", targets: ["XiangqiEngine"])
    ],
    targets: [
        .target(name: "XiangqiCore"),
        .target(name: "XiangqiEngine", dependencies: ["XiangqiCore"]),
        .testTarget(name: "XiangqiCoreTests", dependencies: ["XiangqiCore"]),
        .testTarget(
            name: "XiangqiEngineTests",
            dependencies: ["XiangqiCore", "XiangqiEngine"]
        )
    ]
)
