# Display your first three tiles

Build a single texture from a folder of artwork, then map three regions to three RealityKit cards.

## Run the reference scene

Use a Mac with Xcode, a Swift 6.1 or newer toolchain, and the macOS 26 or iOS 26 SDK. Clone the [repository](https://github.com/SoundBlaster/GridContract), open `Examples/GridAtlasDemo/GridAtlasDemo.xcodeproj` and run the GridAtlasDemo scheme on My Mac or an iOS simulator. Review the build plugin and macro if Xcode asks for trust.

Look for a red poppy, a white daisy and a blue cornflower in that order. Each upright card has two triangles. They share one material. The demo isolates the texture and UV contract. For a larger field see <doc:Instancing>.

## Add the package to a new app

1. Create a SwiftUI app for macOS 26 or iOS 26. In Xcode choose **File → Add Package Dependencies** and enter `https://github.com/SoundBlaster/GridContract.git`. Select `main` for exploration. Pin the tested revision for reproducible builds.
2. Link `GridContracts` and `GridRealityKit` to the application target. Under **Build Phases → Run Build Tool Plug-ins**, add `GridBuildPlugin` once. Keep **Copy Bundle Resources**. For XcodeGen see the [sample target](https://github.com/SoundBlaster/GridContract/blob/main/Examples/GridAtlasDemo/app.yml).
3. Copy the [three source images](https://github.com/SoundBlaster/GridContract/tree/main/Examples/GridAtlasDemo/Sources/DemoTiles/Tiles) into a folder named `Tiles` beside `Tiles.atlas.swift`. Add the Swift file to the target. Keep the source PNGs out of Copy Bundle Resources. The plugin produces `Tiles.png`.

```text
Garden/
  Tiles.atlas.swift
  Tiles/
    poppy.png
    daisy.png
    cornflower.png
```

Put exactly one unconditional, top-level atlas declaration in `Tiles.atlas.swift`.

```swift
import GridContracts

@TextureAtlas
public enum Flower: String {
    case red = "poppy", daisy, cornflower
}
```

The output filename follows `Tiles.atlas.swift`. The string `"poppy"` selects the input PNG. The Swift name `red` is free to describe how the app uses the artwork.

## Load and display the result

For a native app, use the main bundle. This function checks the fixture dimensions and creates the shared material.

```swift
import GridRealityKit
import RealityKit

@MainActor
func loadMaterial() async throws -> UnlitMaterial {
    let atlas = try await AtlasTexture.load("Tiles")
    assert(atlas.width == 288 && atlas.height == 192)
    var material = UnlitMaterial(texture: atlas)
    material.opacityThreshold = 0.5
    return material
}
```

For the complete scene, add [DemoTiles.swift](https://github.com/SoundBlaster/GridContract/blob/main/Examples/GridAtlasDemo/Sources/DemoTiles/DemoTiles.swift) to the target and replace the default SwiftUI app entry file with [GridAtlasDemoApp.swift](https://github.com/SoundBlaster/GridContract/blob/main/Examples/GridAtlasDemo/App/GridAtlasDemoApp.swift). Keep only one `@main` type. The scene uses `DemoTiles.load()` directly and creates a card for each value in `Flower.atlasOrder`. The loader above is a separate diagnostic example.

Run the app. Replace `daisy.png` with another 96 × 192 image and rebuild. Only the center card should change. Follow <doc:FirstAtlas> to change tile order and row layout.

## Use a Swift package target instead

For a SwiftPM library, add the dependency and configure the target that owns the source images. In this example `Tiles/` lives in `Sources/Garden/`.

```swift
// Package.swift, inside dependencies
.package(url: "https://github.com/SoundBlaster/GridContract.git", branch: "main")
```

```swift
// Package.swift, inside targets
.target(name: "Garden", dependencies: [
    .product(name: "GridContracts", package: "GridContract"),
    .product(name: "GridRealityKit", package: "GridContract")
], exclude: ["Tiles"], plugins: [
    .plugin(name: "GridBuildPlugin", package: "GridContract")
])
```

Call `try await AtlasTexture.load("Tiles", in: .module)` inside Garden, where SwiftPM creates the resource accessor. Expose that call through a function if another module needs the texture. Run `swift test --package-path Examples/GridAtlasDemo` in the repository to verify the generated resource reaches RealityKit.

## See Also

- <doc:ArtistGuide>
- <doc:Troubleshooting>
