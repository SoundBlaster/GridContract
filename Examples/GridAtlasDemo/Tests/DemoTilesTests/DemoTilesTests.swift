import Testing
import RealityKit
@testable import DemoTiles

@Test @MainActor func loadsPluginResource() async throws {
    let texture = try await DemoTiles.load()
    #expect(Flower.red.typeID == 0)
    #expect(Flower.atlasSize == [3, 1])
    #expect(texture.width == 288)
    #expect(texture.height == 192)
}
