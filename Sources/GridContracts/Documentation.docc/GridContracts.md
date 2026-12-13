# ``GridContracts``

Keep the tile order, GPU record layout and shader inputs in sync as your artwork changes.

## One million flowers in a single draw call

The experimental FlowerLab renderer drew a field of one million flowers with a single draw call for the meadow. Each GPU instance held a block of up to 256 flowers. A separate benchmark run on an Apple M4 Pro averaged 117.77 FPS at 1920 × 1280.

FlowerLab also uses GridContract to pack koi skins into an atlas and decode one record per school. Its Metal shader computes each fish's path and tail motion.

![Three schools of koi in the FlowerLab pond, with controls for school size and camera angle.](FlowerLab-Fish.png)

See <doc:Instancing> for the layout and <doc:Performance> for what to measure on your own device.

## Build an atlas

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
