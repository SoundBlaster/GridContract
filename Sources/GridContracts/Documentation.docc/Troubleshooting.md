# Diagnose build and rendering problems

Check the generated file, the app bundle and the mesh in that order to narrow down the failure.

## The build fails

| Symptom | Check | Fix |
| --- | --- | --- |
| No packing command in the log | Target membership of `Tiles.atlas.swift` | Add the Swift file to the target, attach GridBuildPlugin and check the suffix. |
| Cannot read sibling directory | Folder path on disk | Place `Tiles/` beside `Tiles.atlas.swift`. A virtual Xcode group alone creates no folder. |
| Missing or unexpected PNG | Exact key and extension | Match the raw value, including case, and remove unused PNGs from the input directory. |
| Wrong tile dimensions | Width and height including transparency | Export again on the shared canvas. A rotated image may have the correct pixel count but the wrong shape. |
| Conflicting output names | Atlas stems across the target | Use unique filenames even when the source folders differ. |
| Wrong case count | Explicit columns times rows | Match capacity exactly or remove the arguments to infer a layout. |

The tool validates all tiles before replacing the output. A previously packed file can remain after an error. Correct the input and check the next build log for `Pack Tiles PNG atlas`.

## Packing succeeds but the app cannot find the texture

1. Inspect the built application. Check `Contents/Resources` on macOS or the application root on iOS. For a SwiftPM library, inspect its nested resource bundle.
2. If the PNG exists only in plugin intermediates, verify the target has a Copy Bundle Resources phase. With XcodeGen, including an ordinary resource such as `Localizable.strings` creates this phase.
3. Pass the stem `"Tiles"` without the extension to `AtlasTexture.load`. Use `.main` for the native app and `.module` inside the SwiftPM target that owns the resource.

## The image looks wrong

- **Upside down** — The atlas uses top-origin rows. For the demo mesh, set top V to `1 - (originY + insetY)` and bottom V to `1 - (originY + height - insetY)`. Check with an asymmetric tile.
- **Wrong species** — Compare the saved string key, current `typeID`, metadata order and grid dimensions. Rebuild caches after reordering.
- **Faint seams** — Inset UVs by half a texel for single-mip sampling. Verify transparent margins and any mip-generation step.
- **Objects jump during culling** — Use the original cell and lane as the random seed. A compacted draw can assign new instance IDs each frame.
- **Corrupt record bytes** — Check that the data texture is linear and that the shader uses integer reads. Verify the four channel names in `@GPURecord` against the generated header.

## See Also

- <doc:GettingStarted>
- <doc:Architecture>
- <doc:CustomShaders>
