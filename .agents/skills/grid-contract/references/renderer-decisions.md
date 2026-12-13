# Renderer decisions

These are application designs. GridContract supplies data layouts and resource tooling. Check what the host actually supports before proposing a renderer change.

## Choose the smallest authoritative input

Ask what changes together, what must survive a save and what the shader can reproduce. Use the smallest example that exposes a mismatch.

| Situation | Input to keep | What the renderer can derive | Check |
| --- | --- | --- | --- |
| Independent props | Mesh key and transform per placement | Batches by compatible geometry, material and region | Moving one prop preserves unrelated batches |
| Meadow | Species, growth, count and seed per cell | Root offsets, scale, orientation and gusts | The same plant stays rooted after culling |
| Orchard | Stable planting position, growth and visible stage | Tree, blossoms and fruit with a shared pose | Changing one stage preserves trunk and neighbors |
| School of fish | Center X/Z, signed rate and phase per group | Local paths, skin variants and tail motion | Reducing the group size keeps surviving fish stable |
| Walking actor | Confirmed path segment and simulation timestamps | Interpolated pose and gait | The actor stops on pause and reaches the authorized endpoint |

Use independent flags when flowers and fruit can coexist. For a road, start with connectivity and orientation if variants are tiled. For painted paving, an edge mask may suffice. Keep navigation rules in the simulation.

## Recover identity in a draw

Track four things separately. The saved key identifies content. The runtime type ID selects an atlas tile and metadata. A source cell and lane identify a placement. The draw-local instance index addresses the current submission.

This Metal example assumes a dense row-major field with nine slots per cell, one slot per instance, a positive column count and a zero base instance.

```metal
uint cell = instanceID / 9u;
uint lane = instanceID % 9u;
uint2 xy = uint2(cell % columns, cell / columns);
```

With 32 columns, slot 153 maps to (17, 0), lane 0. Count 6 activates slots 153 through 158. Bound the count to capacity in the producer. Collapsing the other three slots still incurs vertex work.

If several cards share one mesh instance, first recover the slot from block ID and the card's local index. Guard the padded tail **before** reading the cell texture. If a visibility pass compacts cells, map back to the original cell. If it compacts individual slots, retain the original lane too. Use the stable pair and world seed for variation. Include maximum bending or swim displacement in bounds.

For interleaved schools with one instance per fish, use `group = id % schoolCount` and `lane = id / schoolCount` for a nonempty table with stable group order. Three schools of twelve give 36 fish. Drawing the first 18 keeps six per school. If groups reorder, seed each fish with a stable school key and lane. If a shadow also uses an instance, decode the fish ID before applying this math.

## Share a layer across shaders

Separate logical inputs from texture bindings and rendering passes. One ground shader can blend soil, sand, grass coverage and paving. A vegetation shader can use the same road coverage to suppress sprouts. Water, geometry with wind and opaque ground can each use different shaders. Check available material texture slots and sampling requirements before packing channels together.

For each input, record the world origin, axes, row direction, texels per cell, value range, filter, writer, readers and invalidation rule. Read categorical IDs at integer coordinates. Filter continuous weights when useful. If a physical texture carries both, use the appropriate read for each channel.

**One-road edit.** Put a road at the edge of a chunk. Add one adjacent segment across the boundary. Update both endpoints and expand the affected rectangle to include the mask's influence radius. Clamp to the map and include both chunks. Supply the same revision to paving and vegetation. Check the joint, both sides of the road, distant cells and the result after removal. Test a non-square map with a marker near one corner to expose an axis swap.

Compute raw bytes as `width × height × texelsPerCellX × texelsPerCellY × bytesPerTexel`.

| Data for a 256 × 256 map | Bytes per cell | Raw payload |
| --- | ---: | ---: |
| Two RGBA8 records, one texel each | 8 | 512 KiB |
| One RGBA8 edge mask, 8 × 8 texels | 256 | 16 MiB |

A 16 × 16 cell rectangle of that mask is 64 KiB before borders and alignment. A renderer that recreates the full texture still supplies 16 MiB. Check the real upload path before claiming partial updates. Account separately for staging, additional copies, mip levels and render targets.

## Decide with a capture

Compare a conventional batch and a data-driven version with the same assets, scene seed, camera path, resolution, device and release configuration. Try a static view, a single edit and a moving camera. Include a pause or time-scale change for animated gameplay.

- Record CPU update time and uploaded bytes per change. Distinguish the bytes touched in the model from bytes sent to the GPU.
- Inspect submitted draws per pass and active versus submitted slots. Check shadows, transparent overlap and expensive shader branches. One shared atlas gives no draw-count guarantee.
- Compare frame presentation intervals, p95/p99 frame time, GPU time and peak memory. Count displayed cadence separately from simulation ticks or UI updates.
- Check silhouettes, seam continuity, stable variation and motion at the edge of visibility. Report measured values separately from estimates. A simpler transform batch can win for a small grove.

See [instancing](https://soundblaster.github.io/GridContract/documentation/gridcontracts/instancing/) and [performance](https://soundblaster.github.io/GridContract/documentation/gridcontracts/performance/) for more worked examples.
