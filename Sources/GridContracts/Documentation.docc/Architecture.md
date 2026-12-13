# Follow a cell from Swift to the screen

Trace the same flower through its saved key, runtime ID, metadata and texture coordinates.

## Separate stable keys from packed indices

Consider `case red = "poppy", daisy, cornflower`. Save `"poppy"` in persistent data. Resolve it with `Flower(rawValue:)` when loading. Handle a missing key explicitly, for example by rejecting incompatible content or selecting a known fallback.

| Value | Meaning | Example |
| --- | --- | --- |
| String key | Persistent identity and PNG stem | `"poppy"` |
| `typeID` | Zero-based position in this build | `0` |
| Cell index | Position of a record in the world grid | `17` |
| Instance index | Slot submitted by the renderer | `153` for the first of nine slots in cell 17 |
| `uvRect` | Normalized top-left origin and extent | `(0, 0, 1/3, 1)` |

## Bind related data once

```text
Tiles.atlas.swift ── macro ──► atlasOrder, typeID, atlasSize, uvRect
       │
       └── plugin + Tiles/*.png ──► Tiles.png

instance 153 ──► cell 17 ──► typeID 0 ──┬──► metadata[0]
                                        └──► tile 0 in Tiles.png
```

The Swift macro and host tool share the same parser. Put one atlas in each `*.atlas.swift` source. The plugin validates filenames, packs the PNG and registers the result with the build. Supply your own per-type values in a dictionary, then use ``AtlasLayout/orderedTiles(_:)`` to align them with the texture.

```swift
let heights: [Flower: Float] = [.daisy: 0.35, .red: 0.6, .cornflower: 0.65]
let table = try Flower.orderedTiles(heights)
// [0.6, 0.35, 0.65]
```

## Handle a layout change

Eight cases produce four columns and two rows. Appending a ninth case changes the grid to three by three. Type 4 keeps its ID but moves from column 0 to column 1 of the second row. Recompute UVs from ``AtlasLayout/uvRect`` whenever the layout changes. After reordering, also rebuild cached cell IDs and metadata from stable keys.

An inferred layout minimizes columns plus rows, then unused slots, with columns at least as numerous as rows. Use ``TextureAtlas(columns:rows:)`` to require an exact capacity. IDs fit in one byte, so each atlas accepts 1 through 256 cases. A spare slot has no ID.

## See Also

- <doc:Instancing>
- <doc:CustomShaders>
