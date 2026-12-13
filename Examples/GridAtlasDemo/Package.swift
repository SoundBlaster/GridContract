// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "GridAtlasDemo",
    platforms: [.macOS("26.0"), .iOS("26.0")],
    products: [.library(name: "DemoTiles", targets: ["DemoTiles"])],
    dependencies: [.package(name: "GridContracts", path: "../..")],
    targets: [
        .target(name: "DemoTiles", dependencies: [
            .product(name: "GridContracts", package: "GridContracts"),
            .product(name: "GridRealityKit", package: "GridContracts")
        ], exclude: ["Tiles"], plugins: [
            .plugin(name: "GridBuildPlugin", package: "GridContracts")
        ]),
        .testTarget(name: "DemoTilesTests", dependencies: ["DemoTiles"])
    ]
)
