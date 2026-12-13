# ``GridContracts``

Keep the tile order, GPU record layout and shader inputs in sync as your artwork changes.

Start with three PNGs and a Swift enum. The build plugin packs one texture, and the macro gives each case a tile rectangle. The renderer chooses the meshes, materials and number of instances.

```swift
import GridContracts

@TextureAtlas
enum Flower: String {
    case red = "poppy"
    case daisy, cornflower
}

let tile = Flower.daisy.uvRect
let id = Flower.daisy.typeID
```

Open the [sample project](https://github.com/SoundBlaster/GridContract/tree/main/Examples/GridAtlasDemo) or follow <doc:GettingStarted> to add an atlas to an existing app. The package targets macOS 26 and iOS 26. The PNG compiler runs on a Mac.

See the [GridRealityKit reference](https://soundblaster.github.io/GridContract/documentation/gridrealitykit/) for texture loading and the supported upload formats.

## Topics

### Build your first scene

- <doc:GettingStarted>
- <doc:ArtistGuide>
- <doc:Architecture>
- <doc:FirstAtlas>

### Drive a renderer

- <doc:Instancing>
- <doc:CustomShaders>
- <doc:Performance>
- <doc:Troubleshooting>

### Declare and pack tiles

- ``TextureAtlas()``
- ``TextureAtlas(columns:rows:)``
- ``AtlasLayout``
- ``AtlasError``
- ``PNGAtlasBuilder``
- ``PNGAtlasError``

### Exchange data with Metal

- ``GPURecord(_:_:_:_:_:)``
- ``TexelFormat``
- ``PixelFormat``
- ``MetalHeader``
