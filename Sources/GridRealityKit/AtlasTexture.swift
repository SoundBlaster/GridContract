import CoreGraphics
import Foundation
import GridContracts
import ImageIO
import RealityKit

/// An invalid dimension, byte-pixel count or format detected before the GPU upload.
public enum AtlasTextureError: Error, Equatable {
    /// The width or height is nonpositive or the byte count overflows an Int.
    case invalidDimensions(width: Int, height: Int)
    /// The supplied array length differs from width times height.
    case pixelCountMismatch(expected: Int, actual: Int)
    /// The requested format cannot be represented by this RGBA8 uploader.
    case unsupportedPixelFormat(PixelFormat)
}

/// Creates single-mip RealityKit textures from bundled artwork and tightly packed byte records.
@MainActor
public enum AtlasTexture {
    /// Upload tightly packed RGBA8 pixels in top-to-bottom row order.
    /// Accepts both linear and sRGB unsigned normalized RGBA8 formats.
    public static func texture(_ pixels: [SIMD4<UInt8>], width: Int, height: Int,
                               format: PixelFormat) async throws -> TextureResource {
        guard format == .rgba8Unorm || format == .rgba8Unorm_srgb else {
            throw AtlasTextureError.unsupportedPixelFormat(format)
        }
        let bytesPerRow = try rowStride(width: width, height: height)
        let expectedCount = width * height
        guard pixels.count == expectedCount else {
            throw AtlasTextureError.pixelCountMismatch(expected: expectedCount, actual: pixels.count)
        }
        let data = pixels.withUnsafeBytes { Data($0) }
        return try await TextureResource(
            dimensions: .dimensions(width: width, height: height),
            format: .raw(pixelFormat: format),
            contents: .init(mipmapLevels: [.mip(data: data, bytesPerRow: bytesPerRow)])
        )
    }

    /// Load a bundle PNG as premultiplied sRGB RGBA8 with row zero at the top.
    public static func load(_ name: String, in bundle: Bundle = .main) async throws -> TextureResource {
        guard let url = bundle.url(forResource: name, withExtension: "png") else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: "\(name).png"])
        }
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let space = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw CocoaError(.fileReadCorruptFile, userInfo: [NSURLErrorKey: url])
        }

        let width = image.width
        let height = image.height
        let bytesPerRow = try rowStride(width: width, height: height)
        var pixels = Array(repeating: SIMD4<UInt8>.zero, count: width * height)
        try pixels.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(
                data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: bytesPerRow, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else {
                throw CocoaError(.fileReadUnknown, userInfo: [NSURLErrorKey: url])
            }
            context.setBlendMode(.copy)
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return try await texture(pixels, width: width, height: height, format: .rgba8Unorm_srgb)
    }

    private static func rowStride(width: Int, height: Int) throws -> Int {
        let bytesPerPixel = MemoryLayout<SIMD4<UInt8>>.stride
        guard width > 0, height > 0, width <= Int.max / bytesPerPixel / height else {
            throw AtlasTextureError.invalidDimensions(width: width, height: height)
        }
        return width * bytesPerPixel
    }
}
