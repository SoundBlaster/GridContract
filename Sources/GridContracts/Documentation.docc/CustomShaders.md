# Decode a cell in Metal

Choose the channel order in Swift once and generate a matching Metal reader.

## Upload raw values

Use the `Cell` declaration from <doc:Instancing>. For a single record, the following function creates a one-pixel data texture. For a field, use `cells.map(\.gpuTexel)` and the actual grid dimensions.

```swift
import GridRealityKit
import RealityKit

@MainActor
func cellTexture(_ cell: Cell) async throws -> TextureResource {
    try await AtlasTexture.texture(
        [cell.gpuTexel], width: 1, height: 1, format: Cell.gpuFormat
    )
}
```

Use linear `.rgba8Unorm` for byte records. An sRGB conversion would alter their numeric values. Use `.rgba32Float` with four Swift `Float` properties when you need signed speeds or world coordinates. Each float record uses 16 bytes. The provided byte uploader only accepts RGBA8, so use your renderer's float texture upload path for that format.

## Generate a header on the Mac

The PNG plugin handles artwork. For a custom Metal decoder, share the Swift file containing `Cell` between your app and a macOS command-line target called `GardenAssetGen`. Link GridContracts to both targets. Put the following code in the tool's `main.swift`.

```swift
import Foundation
import GridContracts

let source = try MetalHeader.render([Cell.metalRecord])
let output = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(
    at: output.deletingLastPathComponent(), withIntermediateDirectories: true
)
try Data(("#pragma once\n" + source).utf8).write(to: output, options: .atomic)
```

Add the tool as an app target dependency without embedding it. Before Compile Sources add a Run Script phase with the following paths for a standard Xcode products layout.

| Field | Value |
| --- | --- |
| Input 0 | `$(BUILD_DIR)/$(CONFIGURATION)/GardenAssetGen` |
| Input 1 | `$(SRCROOT)/Garden/GPURecords.swift` |
| Output 0 | `$(BUILT_PRODUCTS_DIR)/include/Garden/GridRecords.generated.h` |

```sh
set -eu
"$SCRIPT_INPUT_FILE_0" "$SCRIPT_OUTPUT_FILE_0"
```

If your build uses custom products paths, adjust the tool location and header search path together. Register each record exactly once in ``MetalHeader/render(_:)``. Moving a Swift property keeps the channel order. Changing a quoted channel changes the wire format, so regenerate cached textures.

## Read a tile

This Metal helper expects an in-bounds cell coordinate, a valid type ID and a positive column count. Bind the linear data texture separately from the color atlas. Read the data at an integer coordinate to avoid mixing neighboring IDs.

```metal
#include <Garden/GridRecords.generated.h>
using namespace metal;

uint2 tileAt(texture2d<float, access::read> records,
             uint2 cellXY, uint columns) {
    auto cell = grid::decodeCell(records.read(cellXY));
    return uint2(cell.type % columns, cell.type / columns);
}
```

For bytes the generated decoder multiplies the normalized value by 255 and rounds. Float channels pass through unchanged. In a RealityKit geometry modifier, derive the record coordinate from `params.geometry().instance_id()` and read the custom texture. Pass the tile coordinates to the surface shader using a custom attribute.

For a local UV measured from the top left, this Metal expression samples the centers of the edge texels. Supply the grid size in tiles and atlas size in pixels as `float2` values.

```metal
float2 inset = 0.5f * gridSize / atlasPixels;
float2 local = mix(inset, 1.0f - inset, localUV);
float2 atlasUV = (float2(tile) + local) / gridSize;
```

For bottom-origin mesh coordinates, convert V once. For the demo's `UnlitMaterial`, the equivalent conversion happens when the mesh is built. Compare the top and bottom edges of a known asymmetric tile to detect a second flip.

## See Also

- ``GPURecord(_:_:_:_:_:)``
- <doc:Troubleshooting>
