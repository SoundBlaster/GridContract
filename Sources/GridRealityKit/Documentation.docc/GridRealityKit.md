# ``GridRealityKit``

Load a packed color atlas or upload RGBA8 cell data as a RealityKit texture.

Use the bundle that owns the PNG. A native app normally uses the default main bundle. Call `AtlasTexture.load("Tiles", in: .module)` from the SwiftPM target that produced the resource.

```swift
import GridRealityKit
import RealityKit

@MainActor
func makeCardMaterial() async throws -> UnlitMaterial {
    let atlas = try await AtlasTexture.load("Tiles")
    var material = UnlitMaterial(texture: atlas)
    material.opacityThreshold = 0.5
    return material
}
```

The loader decodes a PNG to premultiplied sRGB RGBA8 with a single mip level. For cell data, pass tightly packed `SIMD4<UInt8>` pixels and `.rgba8Unorm`. The byte uploader accepts linear and sRGB RGBA8. A float record requires a separate upload path.

See [the atlas guide](https://soundblaster.github.io/GridContract/documentation/gridcontracts/gettingstarted/) for the build plugin, sample artwork and mesh.

## Topics

### Create a texture

- ``AtlasTexture``
- ``AtlasTextureError``
