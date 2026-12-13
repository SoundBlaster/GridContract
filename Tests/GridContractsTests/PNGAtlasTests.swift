#if os(macOS)
import CoreGraphics
import Foundation
import GridContracts
import ImageIO
import Testing

@TextureAtlas(columns: 2, rows: 2)
private enum Token: String {
    case sun = "yellow sun", leaf, water, earth
}

@TextureAtlas
private enum FiveTiles: String {
    case sun = "yellow sun", leaf, water, earth, moon
}

private struct Tiles {
    let folder: URL
    let output: URL
    let root: URL

    init() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        folder = root.appendingPathComponent("Art with spaces")
        output = root.appendingPathComponent("Bundle/Test.png")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    func file(_ name: String) -> URL { folder.appendingPathComponent(name + ".png") }

    func write(_ name: String, _ color: UInt8, width: Int = 1, height: Int = 2) throws {
        let bytes = (0..<(width * height)).flatMap { i -> [UInt8] in
            i == 0 ? [color, 0, 0, 255] : [0, 0, 0, 0]
        }
        let provider = try #require(CGDataProvider(data: Data(bytes) as CFData))
        let image = try #require(CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent))
        let destination = try #require(CGImageDestinationCreateWithURL(file(name) as CFURL,
                                                                       "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        try #require(CGImageDestinationFinalize(destination))
    }

    func populate() throws {
        try write("earth", 40)
        try write("water", 30)
        try write("leaf", 20)
        try write("yellow sun", 10)
    }

    func pack() throws {
        try Token.buildPNGAtlas(from: folder, to: output)
    }

    func read(width: Int = 2) throws -> [SIMD4<UInt8>] {
        let source = try #require(CGImageSourceCreateWithURL(output as CFURL, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        try #require(image.width == width && image.height == 4)
        var pixels = Array(repeating: SIMD4<UInt8>.zero, count: width * 4)
        try pixels.withUnsafeMutableBytes { bytes in
            let context = try #require(CGContext(data: bytes.baseAddress, width: width, height: 4,
                bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: 4))
        }
        return pixels
    }
}

@Test func spareSlotIsTransparentAndHasNoID() throws {
    let tiles = try Tiles()
    defer { try? FileManager.default.removeItem(at: tiles.root) }
    try tiles.populate()
    try tiles.write("moon", 50)
    #expect(FiveTiles.atlasSize == [3, 2])
    #expect(FiveTiles.atlasOrder.map(\.typeID) == [0, 1, 2, 3, 4])
    try FiveTiles.buildPNGAtlas(from: tiles.folder, to: tiles.output)
    let pixels = try tiles.read(width: 3)
    #expect(pixels.map(\.x) == [10, 20, 30, 0, 0, 0, 40, 50, 0, 0, 0, 0])
    #expect(pixels[8] == .zero && pixels[11] == .zero)
    let source = Dictionary(uniqueKeysWithValues: FiveTiles.atlasOrder.map {
        ($0, [($0.typeID + 1) * 10, 0])
    })
    let packed = try FiveTiles.packAtlas(source, width: 1, height: 2, padding: 0)
    #expect(packed == pixels.map(\.x))
}

@Test func pngTilesUseEnumOrderAndPreserveAlpha() throws {
    let tiles = try Tiles()
    defer { try? FileManager.default.removeItem(at: tiles.root) }
    try tiles.populate()
    try tiles.pack()
    let pixels = try tiles.read()
    #expect(pixels.map(\.x) == [10, 20, 0, 0, 30, 40, 0, 0])
    #expect(pixels.map(\.w) == [255, 255, 0, 0, 255, 255, 0, 0])
    try tiles.write("leaf", 55)
    try tiles.pack()
    #expect(try tiles.read().map(\.x) == [10, 55, 0, 0, 30, 40, 0, 0])
}

@Test func pngErrorsIdentifySourceAndPreserveLastOutput() throws {
    let tiles = try Tiles()
    defer { try? FileManager.default.removeItem(at: tiles.root) }
    try tiles.populate()
    try tiles.pack()
    let original = try Data(contentsOf: tiles.output)
    try tiles.write("yellow sun", 10, width: 2, height: 1)
    #expect(throws: PNGAtlasError.size(tiles.file("yellow sun"), expected: [1, 2], actual: [2, 1])) {
        try tiles.pack()
    }
    try tiles.write("yellow sun", 10)
    try tiles.write("leaf", 20, width: 2, height: 1)
    #expect(throws: PNGAtlasError.size(tiles.file("leaf"), expected: [1, 2], actual: [2, 1])) {
        try tiles.pack()
    }
    try Data("not a PNG".utf8).write(to: tiles.file("leaf"))
    #expect(throws: PNGAtlasError.invalidPNG(tiles.file("leaf"))) { try tiles.pack() }
    try FileManager.default.removeItem(at: tiles.file("leaf"))
    #expect(throws: PNGAtlasError.missing(tiles.file("leaf"))) { try tiles.pack() }
    try tiles.write("leaf", 20)
    try tiles.write("unused", 255)
    #expect(throws: PNGAtlasError.unexpected(tiles.file("unused"))) { try tiles.pack() }
    #expect(try Data(contentsOf: tiles.output) == original)
}
#endif
