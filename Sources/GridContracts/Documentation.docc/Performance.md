# Budget texture and instance costs

Estimate payload size first, then measure what the renderer actually submits and shades.

## Count bytes and slots separately

A 32 × 32 field with nine slots per cell needs 1,024 cell records and 9,216 slots. One linear RGBA8 texel per cell consumes 4,096 bytes. A 16-byte float record per cell consumes 16,384 bytes. A 16 × 16 changed region accounts for 1,024 bytes of RGBA8 data **if** the renderer supports a partial update. `AtlasTexture.texture` creates a new texture from a complete array.

| Allocation | Calculation | Payload |
| --- | --- | --- |
| Three flower tiles, single mip | 288 × 192 × 4 | 216 KiB |
| Eight flower tiles | 384 × 384 × 4 | 576 KiB |
| Five 256 × 128 skins in six slots | 768 × 256 × 4 | 768 KiB |

These numbers exclude meshes, instance transforms, row alignment, temporary decoding buffers and render targets. A small PNG on disk can still produce a large GPU allocation.

## Decide where to spend work

- Cache each atlas across frames. Update cell data at the rate at which the world changes.
- Profile empty slots. Six active lanes out of nine still submit nine lanes in a fixed-slot draw. Compact when the saved GPU time exceeds the cost of building the visible list.
- Keep bounds conservative enough for wind, rotation and swimming paths. Test at the edge of the screen with the largest displacement.
- Try separate batches for expensive variants. Instance count, material passes, shadows and transparent overlap all affect the result. One shared texture alone gives no draw-count guarantee.

## Compare on the target device

Use a Release build, fixed camera path and the same scene seed for both runs. Capture an overhead view, a close view and a slow orbit. Record frame time, drawn instances, draw calls, GPU time and peak memory. At 60 Hz the frame budget is about 16.7 ms, and at 120 Hz it is about 8.3 ms.

Check the image as well. Look for disappearing cards at the edges, variation changing when visibility changes, and wind freezing at distance transitions. Repeat on a physical device before treating simulator results as a performance target.

## See Also

- <doc:Instancing>
- <doc:ArtistGuide>
