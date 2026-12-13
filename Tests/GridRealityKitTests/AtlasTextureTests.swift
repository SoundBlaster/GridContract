import Foundation
import GridRealityKit
import Metal
import RealityKit
import Testing

#if os(macOS)
import CoreGraphics
import ImageIO
#endif

@MainActor
@Test(arguments: [SIMD2(0, 1), SIMD2(1, -1), SIMD2(Int.max, 1), SIMD2(3, Int.max / 4)])
func textureRejectsNonpositiveOrOverflowingDimensions(dimensions: SIMD2<Int>) async {
    await #expect(throws: AtlasTextureError.invalidDimensions(width: dimensions.x, height: dimensions.y)) {
        _ = try await AtlasTexture.texture([], width: dimensions.x, height: dimensions.y, format: .rgba8Unorm)
    }
}

@MainActor
@Test(arguments: [1, 3])
func textureRejectsPixelCountMismatch(count: Int) async {
    await #expect(throws: AtlasTextureError.pixelCountMismatch(expected: 2, actual: count)) {
        _ = try await AtlasTexture.texture(Array(repeating: .zero, count: count), width: 2, height: 1,
                                           format: .rgba8Unorm)
    }
}

@MainActor
@Test(arguments: [MTLPixelFormat.r8Unorm, .rgba32Float])
func textureRejectsFormatsIncompatibleWithRGBA8(format: MTLPixelFormat) async {
    await #expect(throws: AtlasTextureError.unsupportedPixelFormat(format)) {
        _ = try await AtlasTexture.texture([.zero], width: 1, height: 1, format: format)
    }
}

@MainActor
@Test func loadReportsMissingPNGWithTheResourceName() async {
    let name = UUID().uuidString
    do {
        _ = try await AtlasTexture.load(name)
        Issue.record("Expected the missing PNG to throw")
    } catch let error as CocoaError {
        #expect(error.code == .fileNoSuchFile)
        #expect(error.userInfo[NSFilePathErrorKey] as? String == "\(name).png")
    } catch {
        Issue.record("Expected CocoaError, got \(error)")
    }
}

#if os(macOS)
@MainActor
@Test func loadUsesExplicitBundleAndCreatesSRGBTexture() async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let bundleURL = root.appendingPathComponent("Fixture.bundle")
    let contents = bundleURL.appendingPathComponent("Contents")
    let resources = contents.appendingPathComponent("Resources")
    try FileManager.default.createDirectory(at: resources, withIntermediateDirectories: true)
    let info: [String: Any] = [
        "CFBundleIdentifier": "com.soundblaster.GridRealityKitTests.\(root.lastPathComponent)",
        "CFBundlePackageType": "BNDL"
    ]
    let infoData = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
    try infoData.write(to: contents.appendingPathComponent("Info.plist"))

    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let provider = try #require(CGDataProvider(data: Data([255, 0, 0, 255, 0, 255, 0, 128]) as CFData))
    let image = try #require(CGImage(width: 1, height: 2, bitsPerComponent: 8, bitsPerPixel: 32,
                                    bytesPerRow: 4, space: space,
                                    bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue),
                                    provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent))
    let pngURL = resources.appendingPathComponent("Atlas.png")
    let destination = try #require(CGImageDestinationCreateWithURL(pngURL as CFURL, "public.png" as CFString, 1, nil))
    CGImageDestinationAddImage(destination, image, nil)
    try #require(CGImageDestinationFinalize(destination))

    let bundle = try #require(Bundle(url: bundleURL))
    let result = try await AtlasTexture.load("Atlas", in: bundle)
    #expect(result.width == 1)
    #expect(result.height == 2)
    #expect(result.pixelFormat == .rgba8Unorm_srgb)
}
#endif
