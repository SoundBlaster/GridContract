# GridContract

![Three schools of koi swimming in the FlowerLab pond.](Sources/GridContracts/Documentation.docc/Resources/FlowerLab-Fish.png)

**Build data-driven scenes in Swift and Metal, from meadows to schools of fish.**

[![Swift tools 6.1+](https://img.shields.io/badge/Swift%20tools-6.1%2B-F05138?logo=swift&logoColor=white)](Package.swift)
[![Swift Package Manager](https://img.shields.io/badge/SwiftPM-supported-F05138)](#add-an-atlas)
[![iOS 26+](https://img.shields.io/badge/iOS-26%2B-24292F)](Package.swift)
[![macOS 26+](https://img.shields.io/badge/macOS-26%2B-24292F)](Package.swift)
[![Metal](https://img.shields.io/badge/Metal-GPU%20records-6554C0)](https://soundblaster.github.io/GridContract/documentation/gridcontracts/customshaders/)
[![RealityKit](https://img.shields.io/badge/RealityKit-texture%20loader-6554C0)](https://soundblaster.github.io/GridContract/documentation/gridrealitykit/)

[![DocC build and deployment](https://github.com/SoundBlaster/GridContract/actions/workflows/documentation.yml/badge.svg?branch=main)](https://github.com/SoundBlaster/GridContract/actions/workflows/documentation.yml)
[![Documentation](https://img.shields.io/badge/Documentation-DocC-0969DA)](https://soundblaster.github.io/GridContract/)
[![First atlas tutorial](https://img.shields.io/badge/Tutorial-First%20atlas-0969DA)](https://soundblaster.github.io/GridContract/tutorials/gridcontracts/firstatlas/)
[![Demo project](https://img.shields.io/badge/Demo-GridAtlasDemo-0969DA)](Examples/GridAtlasDemo)
[![Codex skill](https://img.shields.io/badge/Codex-GridContract%20skill-0969DA)](.agents/skills/grid-contract/SKILL.md)

[![Apache 2.0 license](https://img.shields.io/badge/License-Apache%202.0-2DA44E)](LICENSE)
[![GitHub stars](https://img.shields.io/github/stars/SoundBlaster/GridContract?logo=github)](https://github.com/SoundBlaster/GridContract)
[![Open GitHub issues](https://img.shields.io/github/issues/SoundBlaster/GridContract?logo=github)](https://github.com/SoundBlaster/GridContract/issues)

Drop in your PNGs and declare your variants in a Swift enum. GridContract packs the texture atlas at build time and keeps tile IDs and UVs in sync with your artwork. Describe your cell or group data in Swift and generate the matching Metal decoder for your renderer.

In the experimental FlowerLab renderer, **one million flowers fit in a single draw call for the meadow**. A separate run averaged 117.77 FPS on an Apple M4 Pro at 1920 × 1280. In the pond above, each school has one data record and the shader animates the individual koi.

The package targets iOS 26 and macOS 26 with Swift tools 6.1 and SwiftSyntax 601. GridContracts provides the `@TextureAtlas` and `@GPURecord` macros. GridBuildPlugin packs PNGs on the Mac, and GridRealityKit adds a RealityKit texture loader.

## Try it

Open [GridAtlasDemo](Examples/GridAtlasDemo/GridAtlasDemo.xcodeproj) in Xcode.
Run the GridAtlasDemo scheme on a Mac or iOS simulator. Three cards share
one generated texture. Change a PNG and build again. The [example guide](Examples/GridAtlasDemo/README.md)
explains the SwiftPM and native app configurations.

## Use the Codex skill

The [GridContract skill](.agents/skills/grid-contract/SKILL.md) covers atlas
changes, Swift-to-Metal records and renderer design. To use it in a consuming
project, copy the whole `.agents/skills/grid-contract/` directory into that
project's `.agents/skills/` directory. Adding the Swift package alone does
not install the skill.

Try one of these prompts in Codex.

- `$grid-contract Add a ninth plant and verify the saved keys, UVs and metadata after repacking.`
- `$grid-contract Trace a wrong fish skin from its enum case to the Metal lookup.`
- `$grid-contract Design a road mask shared by ground and vegetation. Estimate upload costs for a one-cell edit.`

## Add an atlas

1. Add the package and link GridContracts and GridRealityKit to the target.
   Under Build Phases → Run Build Tool Plug-ins add GridBuildPlugin once.
   Keep the standard Copy Bundle Resources phase. With XcodeGen, include
   an ordinary resource such as Localizable.strings so it emits that phase.
2. Put a single top-level `@TextureAtlas` String enum in `Plants.atlas.swift`.
   Add this Swift file to the target. Next to it create a folder `Plants/`.
   Keep the source PNGs out of Copy Bundle Resources. The plugin reads
   them directly. A second file `FishSkins.atlas.swift` and folder `FishSkins/`
   produce a separate atlas with the same plugin.
3. Build and call `try await AtlasTexture.load("Plants")` from the app.
   The output name follows the filename stem, independently of the enum
   name. Choose a unique stem for each atlas in a target. Avoid conditional
   cases and declarations. The plugin and macro share a SwiftSyntax parser
   for case order, explicit string keys and grid dimensions.

For SwiftPM, add the repository to your package dependencies. Once you
have tested a revision, pin it for reproducible builds.

```swift
.package(url: "https://github.com/SoundBlaster/GridContract.git", branch: "main")
```

Use the repository identity `GridContract` with the product names below.

```swift
.target(name: "Garden", dependencies: [
    .product(name: "GridContracts", package: "GridContract"),
    .product(name: "GridRealityKit", package: "GridContract")
], exclude: ["Plants"], plugins: [
    .plugin(name: "GridBuildPlugin", package: "GridContract")
])
```

Use `try await AtlasTexture.load("Plants", in: .module)` **inside Garden**.
SwiftPM bundles the plugin output in that module. The example under
`Examples/GridAtlasDemo` in the repository exercises both routes.

## Tile identity

```swift
import GridContracts

@TextureAtlas
enum Plant: String {
    case poppy, daisy, lavender, gentian
    case cornflower, dandelion, columbine, foxglove
}
```

1. Declare 1 to 256 cases, in row-major order starting at zero.
   The enum can use explicit stable string keys such as `case poppy = "papaver"`.
   Persist the string keys. Reordering cases changes the transient UInt8 IDs.
   Rebuild all dependent textures and cell records together.
2. For this example, drop one PNG per case into `Plants/` and build.
   Match the raw value exactly, including case. Use `cornflower.png` for
   `.cornflower` and `papaver.png` for the explicit key above. Replace a
   drawing under the same name to update it on the next build. To add
   a species, append a case in `Plants.atlas.swift` and add its PNG.
   No project regeneration or file list edit is needed for PNG changes.
3. Upload the atlas once. Use `Plant.atlasSize` for the shader grid,
   `Plant.cornflower.typeID` for the cell (4), and
   `Plant.cornflower.uvRect` for the normalized origin and extent
   (0, 0.5, 0.25, 0.5). `Plant.orderedTiles(metadata)` applies the same
   order to a keyed table of material parameters or texture array layers.
   The sample uses a single mip and samples half a texel inside tile edges.
   Supply gutters and per-tile mip generation before using mipmaps.

## Automatic grid

`@TextureAtlas` chooses the grid at compile time from the case count alone.
It minimizes columns + rows, then unused slots, keeping columns ≥ rows.
It does not inspect artwork. The host tool and app agree on dimensions
even when the original PNG files are unavailable at runtime.

| Cases | Columns × rows | Unused slots |
| --- | --- | --- |
| 1 | 1 × 1 | 0 |
| 5 | 3 × 2 | 1 |
| 8 | 4 × 2 | 0 |
| 9 | 3 × 3 | 0 |
| 11 | 4 × 3 | 1 |

For example, append `case iris` and add `Plants/iris.png`. The new ID is 8.
Cornflower keeps ID 4 and moves to the center tile. Read UVs from the
rebuilt layout. Select random IDs using `atlasOrder.count` because unused
slots are transparent in the PNG and have no IDs.

To require a specific layout, use `@TextureAtlas(columns: 4, rows: 2)`.
Both dimensions must be positive integer literals. The compiler checks
that the case count matches the exact grid capacity.

## Pack PNG artwork on the build host

Use a flat, dedicated input folder. Each tile must be a single-frame PNG
with the same pixel dimensions, including transparent margins. Hidden
files and non-PNGs are ignored. For size errors, the most common
size is used as the reference. Ties follow case order.
The output uses sRGB with alpha, row zero at the top. The eight-plant example uses
96 × 192 tiles for a 384 × 384 atlas. For the two-triangle flower mesh,
keep the stem rooted at the bottom center and use a 1:2 aspect ratio.

GridBuildPlugin declares the enum file, the directory and each source
PNG as inputs. The packed PNG is the only generated resource per atlas.
Missing, extra, unreadable or mismatched tiles fail the build with a filename.
Validation completes before an atomic write. Identical bytes skip the write.

For a custom macOS pipeline, the typed packer is also available directly.

```swift
try Plant.buildPNGAtlas(from: sourceFolder, to: outputPNG)
```

Keep the output outside the input folder.

For procedural pixels on either platform, `Plant.packAtlas(tiles, width:height:)`
accepts an enum-keyed dictionary of tightly packed arrays in top-first order.
It checks pixel counts. Callers decoding their own images must check the
source width and height separately. Supply `padding: .zero` for transparent
RGBA pixels in unused slots. Without an explicit padding pixel the generic
packer repeats the last tile, which also works for custom pixel types.

## Texel layout

```swift
@GPURecord(.rgba8Unorm, "type", "growth", "count", "seed")
struct Cell {
    let type, growth, count, seed: UInt8
}

@GPURecord(.rgba32Float, "x", "z", "rate", "phase")
struct School {
    let x, z, rate, phase: Float
}

let cell = Cell(type: Plant.cornflower.typeID, growth: 200, count: 9, seed: 48)
let pixels = [cell.gpuTexel]
let format = Cell.gpuFormat
```

The four quoted field names set R, G, B and A. They must be distinct
direct instance properties. The generated SIMD4 constructor type-checks
their values. Reordering the properties preserves this wire format.
Upload the contiguous texels from `records.map(\.gpuTexel)` using
`Record.gpuFormat`. Never reinterpret the enclosing Swift structs as bytes.

| Format | Swift texel | Stride | Metal read |
| --- | --- | --- | --- |
| rgba8Unorm | SIMD4<UInt8> | 4 bytes | generated uint fields recover bytes in 0...255 |
| rgba32Float | SIMD4<Float> | 16 bytes | generated float fields pass through unchanged |

## Generate the Metal header

The same macro expansion produces `gpuTexel`, `gpuFormat` and
`metalRecord`. Share the Swift file containing the record declarations
between the app and a macOS command-line tool. Link both targets to
GridContracts. Keep the tool entry point out of the app target.

```swift
import Foundation
import GridContracts

let header = try MetalHeader.render([Cell.metalRecord, School.metalRecord])
// GardenAssetGen <output.h>
let output = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: output.deletingLastPathComponent(),
                                        withIntermediateDirectories: true)
try Data(("#pragma once\n" + header).utf8).write(to: output, options: .atomic)
```

In Xcode, make the tool a target dependency of the app without linking
or embedding it. To generate custom Metal decoders,
add a Run Script phase before Compile Sources. An example with standard Xcode product paths follows.

| Setting | Value |
| --- | --- |
| Input 0 | `$(BUILD_DIR)/$(CONFIGURATION)/GardenAssetGen` |
| Input 1 | `$(SRCROOT)/Garden/GPURecords.swift` |
| Output 0 | `$(BUILT_PRODUCTS_DIR)/include/Garden/GridRecords.generated.h` |
| Script | `"$SCRIPT_INPUT_FILE_0" "$SCRIPT_OUTPUT_FILE_0"` |

Use the tool name and shared file paths from your project.
Only the build host runs the generator. The app uses its precompiled Metal library.

```metal
#include <Garden/GridRecords.generated.h>
// Inside the geometry modifier
auto school = grid::decodeSchool(float4(table.read(uint2(group, 0))));
float2 center = float2(school.x, school.z);
float angle = t * school.rate + school.phase;
```

Register each new type once in the array passed to render. Use unique,
Metal-compatible type and field names starting with an ASCII letter.
The generated structs are decoded values, unsuitable for raw buffer
casts. After changing channel order, regenerate any cached input textures.
Generated field names follow the Swift declarations. Renaming a field
also requires updating shader expressions that use its meaning.

## Verification

On a Metal-capable Mac, run `swift test` at the repository root to check
the parser, macros, packing and RealityKit loader. A compute test compiles
the generated source for shuffled layouts and checks both formats on GPU.
Run `swift test --package-path Examples/GridAtlasDemo` to exercise the build
plugin as a consumer and load its generated PNG from the module bundle.

For a negative compiler check, temporarily enable the
`GRID_CONTRACT_DIAGNOSTICS` Swift compilation condition on the test target.
Expect errors for 1 of 8 tiles, 272 tiles, duplicate channels and an unknown
field. Disable the condition to run the normal test suite.

## Build the manual locally

Run the same script as GitHub Actions from the checkout root on a Mac
with Xcode 26 or later. Choose a new output directory for each build.

```sh
site_root=$(mktemp -d)
bash .github/scripts/build-docs.sh "$site_root/GridContract"
python3 -m http.server 8080 --bind 127.0.0.1 --directory "$site_root"
```

Open [the local site](http://127.0.0.1:8080/GridContract/). The script
merges the GridContracts and GridRealityKit references and validates the
tutorial, guides, redirects and static assets. Pull requests run the same
checks. Only builds on `main` can deploy to GitHub Pages.

## License

[Apache License 2.0](LICENSE).
