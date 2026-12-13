#if os(macOS)
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum PNGAtlasError: Error, Equatable, LocalizedError {
    case missing(URL)
    case unexpected(URL)
    case invalidPNG(URL)
    case size(URL, expected: SIMD2<Int>, actual: SIMD2<Int>)
    case invalidKey(String)
    case invalidLayout
    case encoding(URL)

    public var file: URL? {
        switch self {
        case .missing(let url), .unexpected(let url), .invalidPNG(let url),
             .size(let url, _, _), .encoding(let url): url
        case .invalidLayout, .invalidKey: nil
        }
    }

    public var errorDescription: String? {
        switch self {
        case .missing(let url): "Missing \(url.lastPathComponent). Add the PNG or correct its enum raw value."
        case .unexpected(let url): "No matching atlas case for \(url.lastPathComponent). Check spelling and case."
        case .invalidPNG(let url): "Expected a readable, single-frame PNG at \(url.lastPathComponent)."
        case .size(let url, let expected, let actual):
            "\(url.lastPathComponent) is \(actual.x)×\(actual.y) px. Expected \(expected.x)×\(expected.y) px."
        case .invalidKey(let key): "Invalid atlas filename stem '\(key)'. Use a visible filename without a path."
        case .invalidLayout: "Cannot allocate atlas. Check the grid and the 16384 px limit per axis."
        case .encoding(let url): "Could not encode \(url.lastPathComponent)."
        }
    }
}

public extension AtlasLayout {
    /// Build one sRGB atlas on the Mac. Input filenames match the enum raw values exactly.
    static func buildPNGAtlas(from directory: URL, to output: URL) throws {
        try PNGAtlasBuilder.build(keys: atlasOrder.map(\.rawValue), grid: atlasSize, from: directory, to: output)
    }
}

public enum PNGAtlasBuilder {
    /// Build one sRGB atlas using row-major filename stems in the supplied order.
    public static func build(keys: [String], grid: SIMD2<Int>, from directory: URL, to output: URL) throws {
        guard atlasCountFitsGrid(keys.count, grid) else { throw PNGAtlasError.invalidLayout }

        var names = Set(try FileManager.default.contentsOfDirectory(atPath: directory.path)
            .filter { !$0.hasPrefix(".") && $0.lowercased().hasSuffix(".png") })
        let files = try keys.map { stem -> URL in
            guard !stem.isEmpty, !stem.hasPrefix("."), !stem.contains("/"), !stem.contains("\0")
            else { throw PNGAtlasError.invalidKey(stem) }
            let name = stem + ".png"
            let url = directory.appendingPathComponent(name)
            guard names.remove(name) != nil else { throw PNGAtlasError.missing(url) }
            return url
        }
        if let extra = names.min() {
            throw PNGAtlasError.unexpected(directory.appendingPathComponent(extra))
        }

        // Choose the most frequent size, so a bad first tile does not blame the second.
        // Ties follow the enum order. Inspect headers before allocating the canvas.
        var frequencies: [SIMD2<Int>: Int] = [:]
        let inputs = try files.map { url -> (url: URL, source: CGImageSource, size: SIMD2<Int>) in
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  CGImageSourceGetType(source) as String? == UTType.png.identifier,
                  CGImageSourceGetCount(source) == 1,
                  let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                  let width = info[kCGImagePropertyPixelWidth] as? Int,
                  let height = info[kCGImagePropertyPixelHeight] as? Int,
                  width > 0, height > 0 else { throw PNGAtlasError.invalidPNG(url) }
            let size = SIMD2(width, height)
            frequencies[size, default: 0] += 1
            return (url, source, size)
        }
        guard let tile = inputs.max(by: {
            frequencies[$0.size, default: 0] < frequencies[$1.size, default: 0]
        })?.size else { throw PNGAtlasError.invalidLayout }
        if let bad = inputs.first(where: { $0.size != tile }) {
            throw PNGAtlasError.size(bad.url, expected: tile, actual: bad.size)
        }

        guard tile.x <= 16384 / grid.x, tile.y <= 16384 / grid.y,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let canvas = CGContext(data: nil, width: tile.x * grid.x, height: tile.y * grid.y,
                                     bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                     bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { throw PNGAtlasError.invalidLayout }
        if keys.count < grid.x * grid.y {
            let used = keys.count % grid.x
            canvas.clear(CGRect(x: used * tile.x, y: 0, width: (grid.x - used) * tile.x, height: tile.y))
        }
        canvas.setBlendMode(.copy)
        for (index, input) in inputs.enumerated() {
            try autoreleasepool {
                guard let image = CGImageSourceCreateImageAtIndex(input.source, 0, nil),
                      image.width == tile.x, image.height == tile.y
                else { throw PNGAtlasError.invalidPNG(input.url) }
                // PNG row zero starts at the top. Quartz places its origin at the bottom.
                let row = grid.y - 1 - index / grid.x
                canvas.draw(image, in: CGRect(x: index % grid.x * tile.x, y: row * tile.y,
                                              width: tile.x, height: tile.y))
                guard CGImageSourceGetStatusAtIndex(input.source, 0) == .statusComplete
                else { throw PNGAtlasError.invalidPNG(input.url) }
            }
        }

        let bytes = NSMutableData()
        guard let image = canvas.makeImage(),
              let destination = CGImageDestinationCreateWithData(bytes, UTType.png.identifier as CFString, 1, nil)
        else { throw PNGAtlasError.encoding(output) }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw PNGAtlasError.encoding(output) }
        let data = bytes as Data
        if (try? Data(contentsOf: output)) == data { return }
        try FileManager.default.createDirectory(at: output.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try data.write(to: output, options: .atomic)
    }
}
#endif
