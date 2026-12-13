---
name: grid-contract
description: Use when integrating or debugging GridContract in Swift, Metal or RealityKit. Covers @TextureAtlas, GridBuildPlugin, @GPURecord and Metal decoders, plus choosing data layouts for grid-based terrain, vegetation and animated groups.
---

# GridContract

Trace one concrete tile or cell from its source to its rendered appearance. Start with the consumer's pinned package revision, the target that owns the resource and the shader that reads it. Keep any existing save keys, mesh orientation and time source in view.

## Choose the relevant path

- For new artwork, atlas reordering, missing PNGs, color errors or mismatched Metal fields, use [Assets and GPU records](references/assets-and-records.md).
- For shared ground masks, repeated meshes, animated groups, culling or draw-call questions, use [Renderer decisions](references/renderer-decisions.md).

## Keep the boundary explicit

The repository is **GridContract**. The Swift module is **GridContracts**. It defines atlas layouts, GPU records and Metal header generation. **GridBuildPlugin** packs PNGs on the build host. **GridRealityKit** loads textures. Check the installed package manifest before using additional products.

The app owns meshes, materials, instance submission, visibility, animation and update policy. Treat `GridLayers`, `@GridLayers` and `GridInstancing` as design ideas unless the consumer actually provides them. Keep gameplay decisions in the simulation. Derive visual variation from stable source data.

## Verify the change at the boundary it affects

- For asset changes, follow a named key through the generated PNG, metadata lookup and a visible tile. For data changes, use distinct channel values and read them back in Metal.
- For renderer changes, compare the same scene before and after one edit, including the neighboring cells. Check the actual consumer on its target hardware before making performance claims.
- In a GridContract checkout on a Metal-capable Mac, use `swift test` for layout and decoder checks. Use `swift test --package-path Examples/GridAtlasDemo` for the build plugin and module resource bundle. A project consuming the package needs its own integration check.

The [three-card example](https://github.com/SoundBlaster/GridContract/tree/main/Examples/GridAtlasDemo) is a minimal atlas consumer. The [manual](https://soundblaster.github.io/GridContract/) covers setup and the public API.
