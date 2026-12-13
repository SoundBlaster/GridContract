# Expand cells into instances

Use a fixed number of instance slots per cell to recover a stable world position from a draw-local index.

## Choose the record

This renderer design uses one species per cell and up to nine plants per cell. GridContracts supplies the record and tile formats. Your renderer supplies the instance buffer, mesh, bounds and draw submission. The three-card sample uses ordinary entities.

```swift
import GridContracts

@GPURecord(.rgba8Unorm, "type", "growth", "count", "seed")
struct Cell {
    let type, growth, count, seed: UInt8
}

let patch = Cell(type: Flower.daisy.typeID, growth: 200, count: 6, seed: 48)
let texel = patch.gpuTexel  // (1, 200, 6, 48) for the original demo order
```

Store the records in row-major order. For a 32 × 32 field, upload 1,024 records as a 32 × 32 linear RGBA8 texture. Submit 9,216 slots for a full grid. Use a mesh whose base is at local Y = 0 so scaling keeps the roots planted.

## Decode an instance

For an unfiltered draw with zero base instance, this Metal helper maps slot 153 to cell 17, lane 0. In a 32-column grid the cell is at (17, 0). Slots 153 through 158 are active when the count is six.

```metal
// Return cell X, cell Z and the local slot.
uint3 addressFor(uint instanceID, uint columns) {
    uint cell = instanceID / 9u;
    return uint3(cell % columns, cell / columns, instanceID % 9u);
}
```

Read the cell once per vertex invocation using the first two components. For a simple 3 × 3 pattern, use `(lane % 3, lane / 3)` for the subcell, add a fixed offset of 0.5 on both axes, then divide by 3. Add the result to the cell origin. Use the seed to perturb this offset consistently across frames. Clamp the count to nine when preparing records.

If a lane is unused, one option is to collapse all its vertices to the same point in the geometry modifier. This still submits those vertices. To reduce vertex work, compact visible slots before drawing.

## Keep identity through camera changes

When culling or sorting reorders instances, keep a table of original cell indices and lanes. Resolve that pair before hashing variation. A draw-local ID alone can change as the camera moves, making plants jump. Use world position and time for shared gusts, with local height as the bend weight. Expand batch bounds for the maximum displacement.

## Adapt the same layout

| Scene | Per-cell data | Renderer choice |
| --- | --- | --- |
| Field | Species, growth, density, seed | Multiple upright cards with wind |
| Road | Connectivity variant, quarter turn, wear, seed | One flat mesh per occupied cell |
| School | Center X/Z, angular speed, phase | Several fish following local paths |

These layouts are design examples. A school can use a float record and its own swim shader. A road needs a stable mapping from neighboring cells to variants. Different shaders can share the same tile and metadata conventions.

## See Also

- <doc:CustomShaders>
- <doc:Performance>
