# Assets and GPU records

## Wire up a target

For a remote SwiftPM dependency on `SoundBlaster/GridContract`, use the package identity `GridContract` and product `GridContracts`. The demo explicitly aliases its local dependency to `GridContracts`. Check the consuming manifest before copying that alias. Add `GridRealityKit` if the target uses its loader.

Attach `GridBuildPlugin` once to the target containing the atlas source. For this example the file is `Tiles.atlas.swift` and its sibling directory is `Tiles/`.

```swift
import GridContracts

@TextureAtlas
enum Flower: String {
    case red = "poppy", daisy, cornflower
}
```

- Put one unconditional top-level atlas enum in the file. Use a unique file stem within the target.
- Supply exactly `poppy.png`, `daisy.png` and `cornflower.png` in that directory. Match the raw keys and filename case. Use single-frame PNGs of equal width and height across tiles, including margins. Align the point that touches the ground.
- Keep the original PNGs out of the app's Copy Bundle Resources. Keep that phase for the plugin output. In SwiftPM, exclude the input folder from ordinary source discovery as in the demo.
- Look for `Pack Tiles PNG atlas` in the build log. Inspect the final bundle for `Tiles.png`. The stem controls the output name even if the enum is renamed. For 96 × 192 inputs the expected image is 288 × 192.
- Load once with `try await AtlasTexture.load("Tiles")` in a native app or `try await AtlasTexture.load("Tiles", in: .module)` inside the owning SwiftPM target. A failed pack can leave a previous output on disk.

## Keep the indexes aligned

For the declaration above, the first saved key is `"poppy"`, its Swift case is `.red`, and its current `typeID` is 0. Keep a separate occupancy bit or count if zero must also mean empty.

Use a keyed table and let the layout order it. This check belongs in a throwing function in the host or its tests.

```swift
let heights: [Flower: Float] = [.daisy: 0.35, .cornflower: 0.65, .red: 0.60]
let table = try Flower.orderedTiles(heights)
assert(table[Int(Flower.daisy.typeID)] == heights[.daisy])
```

Persist raw keys and handle retired keys explicitly. On reorder, regenerate packed IDs, aligned tables and any cached UVs together. Derive valid IDs from `atlasOrder` with 1–256 cases. A five-case automatic layout has six slots. Slot 5 has no corresponding case. Explicit columns and rows require an exact fit.

**Reflow test.** Append a ninth tile to an automatic eight-tile atlas. The grid changes from 4 × 2 to 3 × 3. ID 4 moves from column 0 to column 1 in the second row. Check that a pre-existing instance still shows the same picture. Derive the new rectangle from `uvRect` or compute tile coordinates from the current `atlasSize` in the shader.

**Sampling test.** Inspect an asymmetric tile on the second row. The packed image starts at the top. Apply a V flip exactly once if the mesh convention requires it. With a single mip, inset each edge by half a texel in atlas space. For mipmaps, plan gutters and per-tile mip generation. The bundle loader returns premultiplied sRGB artwork.

## Share a record with Metal

Place record declarations in a Swift file shared with the host-side generator. Give each channel a distinct property of the format's scalar type. The quoted order controls RGBA even if Swift storage order differs.

```swift
import GridContracts

@GPURecord(.rgba8Unorm, "type", "growth", "count", "seed")
struct PlantCell {
    let seed, type, growth, count: UInt8
}

@GPURecord(.rgba32Float, "x", "z", "rate", "phase")
struct School {
    let x, z, rate, phase: Float
}
```

1. Check that `PlantCell(seed: 197, type: 4, growth: 128, count: 6).gpuTexel` gives `[4, 128, 6, 197]`. Use an atlas with a valid ID 4 when rendering this probe. Include a negative rate for the float test.
2. Upload `cells.map(\.gpuTexel)` in grid order using the record's `gpuFormat`. Swift struct storage may include padding. The RealityKit helper `AtlasTexture.texture` creates a whole RGBA8 texture. Supply a float upload path in the renderer for RGBA32Float.
3. In the Mac generator, call `try MetalHeader.render([PlantCell.metalRecord, School.metalRecord])` and write the header before compiling Metal. Declare the generator and record files as build inputs and the header as an output. The PNG plugin only packs images.
4. Include the generated header. At an in-bounds integer coordinate, call `grid::decodePlantCell(float4(records.read(xy)))`. Use linear data. The decoder restores normalized bytes by multiplying by 255 and rounding. Avoid double conversion. For floats, `grid::decodeSchool` preserves channel values.
5. Change the quoted order in a test fixture. Regenerate both ends and read values by field name. Rebuild stored texels if the wire format changes. Inspect the generated header and the bound texture when a readback fails.

See the [generator setup](https://soundblaster.github.io/GridContract/documentation/gridcontracts/customshaders/) and [GPU round-trip tests](https://github.com/SoundBlaster/GridContract/blob/main/Tests/GridContractsTests/ContractsTests.swift).
