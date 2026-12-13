import Foundation
import RealityKit
import GridRealityKit

public enum DemoTiles {
    @MainActor public static func load() async throws -> TextureResource {
        #if SWIFT_PACKAGE
        try await AtlasTexture.load("Tiles", in: .module)
        #else
        try await AtlasTexture.load("Tiles")
        #endif
    }
}
