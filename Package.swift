// swift-tools-version: 6.1
import CompilerPluginSupport
import PackageDescription

let package = Package(
    name: "GridContracts",
    platforms: [.iOS("26.0"), .macOS("26.0")],
    products: [
        .library(name: "GridContracts", targets: ["GridContracts"]),
        .library(name: "GridRealityKit", targets: ["GridRealityKit"]),
        .plugin(name: "GridBuildPlugin", targets: ["GridBuildPlugin"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax", from: "601.0.1"),
        .package(url: "https://github.com/swiftlang/swift-docc-plugin", from: "1.5.0")
    ],
    targets: [
        .target(name: "GridAtlasSyntax", dependencies: [
            .product(name: "SwiftParser", package: "swift-syntax"),
            .product(name: "SwiftSyntax", package: "swift-syntax")
        ]),
        .macro(name: "GridContractMacros", dependencies: [
            "GridAtlasSyntax",
            .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
            .product(name: "SwiftSyntax", package: "swift-syntax"),
            .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
            .product(name: "SwiftSyntaxMacros", package: "swift-syntax")
        ]),
        .target(name: "GridContracts", dependencies: ["GridContractMacros"]),
        .target(name: "GridRealityKit", dependencies: ["GridContracts"]),
        .executableTarget(name: "GridAssetCompiler", dependencies: ["GridAtlasSyntax", "GridContracts"]),
        .plugin(name: "GridBuildPlugin", capability: .buildTool(), dependencies: ["GridAssetCompiler"]),
        .testTarget(name: "GridAtlasSyntaxTests", dependencies: ["GridAtlasSyntax"]),
        .testTarget(name: "GridRealityKitTests", dependencies: ["GridRealityKit"]),
        .testTarget(name: "GridContractsTests", dependencies: ["GridContracts"],
                    resources: [.process("Probe.metal")])
    ]
)
