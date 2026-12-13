# GridAtlasDemo

Open `GridAtlasDemo.xcodeproj` in this directory. The project links the
local package at the root of this checkout. To regenerate the project
after editing its YAML, run `xcodegen generate` here.
Choose GridAtlasDemo on My Mac or iOS Simulator (OS 26 or later) and run.
Xcode resolves swift-syntax. Review any macro and plugin trust prompts.

The scene should show a poppy, a daisy and a cornflower, left to right.
Each card uses two triangles. All three use the same RealityKit material.
This sample demonstrates resource loading and UV selection.

- `Sources/DemoTiles/Tiles.atlas.swift` defines the order. The case `red`
  has the explicit key `poppy`, so its source file is `Tiles/poppy.png`.
- `GridBuildPlugin` packs the three 96 × 192 PNGs into `Tiles.png` (288 × 192).
  Replace one source PNG and rebuild to see one card change.
- `DemoTiles.load()` loads the output via GridRealityKit. Native app targets
  use the main bundle. SwiftPM targets pass their module bundle.
- `app.yml` shows the complete XcodeGen setup with no Run Script phase.
  Keep a standard Copy Bundle Resources phase. Here XcodeGen emits one
  because the app contains Localizable.strings.

The separate SwiftPM consumer test runs on a Mac with `swift test` here.
It checks the generated ID, grid and uploaded texture dimensions. Both
consumers use the same source files and PNGs.
