// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Yi",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "XiangqiCore", targets: ["XiangqiCore"]),
        .library(name: "XiangqiEngine", targets: ["XiangqiEngine"]),
        .library(name: "XiangqiGame", targets: ["XiangqiGame"]),
        .executable(name: "Yi", targets: ["XiangqiApp"])
    ],
    targets: [
        .target(name: "XiangqiCore"),
        .target(name: "XiangqiEngine", dependencies: ["XiangqiCore"]),
        .target(
            name: "XiangqiGame",
            dependencies: ["XiangqiCore", "XiangqiEngine"]
        ),
        .executableTarget(
            name: "XiangqiApp",
            dependencies: ["XiangqiCore", "XiangqiEngine", "XiangqiGame"]
        ),
        .testTarget(name: "XiangqiCoreTests", dependencies: ["XiangqiCore"]),
        .testTarget(
            name: "XiangqiEngineTests",
            dependencies: ["XiangqiCore", "XiangqiEngine"]
        ),
        .testTarget(
            name: "XiangqiGameTests",
            dependencies: ["XiangqiGame", "XiangqiEngine"]
        )
    ]
)
