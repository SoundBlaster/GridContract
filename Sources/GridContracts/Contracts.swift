import Metal

public enum AtlasError: Error, Equatable {
    case missingTile(String)
    case invalidTile(String)
    case invalidSize
}

/// Infer a row-major grid from the case count. Persist the enum's string key.
@attached(member, names: named(atlasOrder), named(atlasSize), named(typeID))
@attached(extension, conformances: AtlasLayout)
public macro TextureAtlas() =
    #externalMacro(module: "GridContractMacros", type: "TextureAtlasMacro")

/// Require exactly columns × rows cases in row-major order.
@attached(member, names: named(atlasOrder), named(atlasSize), named(typeID))
@attached(extension, conformances: AtlasLayout)
public macro TextureAtlas(columns: Int, rows: Int) =
    #externalMacro(module: "GridContractMacros", type: "TextureAtlasMacro")

public protocol AtlasLayout: RawRepresentable, Hashable where RawValue == String {
    static var atlasOrder: [Self] { get }
    static var atlasSize: SIMD2<Int> { get }
    var typeID: UInt8 { get }
}

func atlasCountFitsGrid(_ count: Int, _ grid: SIMD2<Int>) -> Bool {
    (1...256).contains(grid.x) && (1...256).contains(grid.y) &&
    grid.x * grid.y <= 256 && count > grid.x * (grid.y - 1) && count <= grid.x * grid.y
}

public extension AtlasLayout {
    /// Normalized origin U/V and extent U/V from the first row of the texture.
    var uvRect: SIMD4<Float> {
        let i = Int(typeID)
        let columns = Self.atlasSize.x
        let w = 1 / Float(columns), h = 1 / Float(Self.atlasSize.y)
        return [Float(i % columns) * w, Float(i / columns) * h, w, h]
    }

    static func orderedTiles<T>(_ tiles: [Self: T]) throws -> [T] {
        try atlasOrder.map { key in
            guard let tile = tiles[key] else { throw AtlasError.missingTile(key.rawValue) }
            return tile
        }
    }

    /// Interleave scanlines of equally sized, tightly packed tiles. One element per pixel.
    /// Unused slots repeat the last tile unless a padding pixel is supplied.
    static func packAtlas<Pixel>(_ tiles: [Self: [Pixel]], width: Int, height: Int,
                                 padding: Pixel? = nil) throws -> [Pixel] {
        let columns = atlasSize.x, rows = atlasSize.y
        guard width > 0, height > 0, atlasCountFitsGrid(atlasOrder.count, atlasSize),
              width <= Int.max / height / columns / rows else { throw AtlasError.invalidSize }
        let ordered = try orderedTiles(tiles)
        for (key, tile) in zip(atlasOrder, ordered) where tile.count != width * height {
            throw AtlasError.invalidTile(key.rawValue)
        }
        var result = [Pixel]()
        result.reserveCapacity(width * height * columns * rows)
        for row in 0..<rows {
            for y in 0..<height {
                let scan = (y * width)..<((y + 1) * width)
                for col in 0..<columns {
                    let index = row * columns + col
                    if index >= ordered.count, let padding {
                        result.append(contentsOf: repeatElement(padding, count: width))
                    } else {
                        result.append(contentsOf: ordered[min(index, ordered.count - 1)][scan])
                    }
                }
            }
        }
        return result
    }
}

public enum TexelFormat {
    case rgba8Unorm
    case rgba32Float
}

public typealias PixelFormat = MTLPixelFormat

/// The four field names explicitly select R, G, B and A, regardless of Swift layout.
@attached(member, names: named(gpuTexel), named(gpuFormat), named(metalRecord))
public macro GPURecord(_ format: TexelFormat, _ r: String, _ g: String, _ b: String, _ a: String) =
    #externalMacro(module: "GridContractMacros", type: "GPURecordMacro")
