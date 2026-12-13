import GridContracts
import RealityKit
import SwiftUI

@main
struct GridAtlasDemoApp: App {
    var body: some SwiftUI.Scene {
        WindowGroup("Grid Atlas Demo") {
            FlowerAtlasView()
        }
    }
}

private struct FlowerAtlasView: View {
    @State private var failure: String?

    var body: some View {
        RealityView { content in
            content.camera = .virtual

            let camera = Entity()
            camera.components.set(PerspectiveCameraComponent(
                fieldOfViewInDegrees: 45, fieldOfViewOrientation: .horizontal
            ))
            camera.look(at: .zero, from: [0, 0, 3.4], relativeTo: nil)
            content.add(camera)

            do {
                let atlas = try await DemoTiles.load()
                content.add(try Self.flowerRow(atlas: atlas))
            } catch {
                failure = error.localizedDescription
            }
        }
        .aspectRatio(2, contentMode: .fit)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay {
            if let failure {
                ContentUnavailableView("Couldn’t display the atlas", systemImage: "exclamationmark.triangle",
                                       description: Text(failure))
            }
        }
    }

    private static func flowerRow(atlas: TextureResource) throws -> Entity {
        var material = UnlitMaterial(texture: atlas)
        material.opacityThreshold = 0.5

        let flowers = Flower.atlasOrder
        let center = Float(flowers.count - 1) / 2
        let row = Entity()
        for (index, flower) in flowers.enumerated() {
            let mesh = try cardMesh(uv: flower.uvRect, atlasWidth: atlas.width, atlasHeight: atlas.height)
            let card = ModelEntity(mesh: mesh, materials: [material])
            card.scale.x = (flower.uvRect.z * Float(atlas.width)) / (flower.uvRect.w * Float(atlas.height))
            card.name = flower.rawValue
            card.position.x = (Float(index) - center) * 0.78
            row.addChild(card)
        }
        return row
    }

    private static func cardMesh(uv: SIMD4<Float>, atlasWidth: Int, atlasHeight: Int) throws -> MeshResource {
        // Sample texel centers at each edge to avoid bleeding into neighboring tiles.
        let insetX = 0.5 / Float(atlasWidth)
        let insetY = 0.5 / Float(atlasHeight)
        let left = uv.x + insetX
        let right = uv.x + uv.z - insetX
        // The atlas counts rows from the top. UnlitMaterial uses bottom-origin mesh UVs.
        let top = 1 - (uv.y + insetY)
        let bottom = 1 - (uv.y + uv.w - insetY)

        var card = MeshDescriptor(name: "Flower card")
        card.positions = .init([[-0.5, -0.5, 0], [0.5, -0.5, 0], [0.5, 0.5, 0], [-0.5, 0.5, 0]])
        card.normals = .init(Array(repeating: [0, 0, 1], count: 4))
        card.textureCoordinates = .init([[left, bottom], [right, bottom], [right, top], [left, top]])
        card.primitives = .triangles([0, 1, 2, 0, 2, 3])
        return try MeshResource.generate(from: [card])
    }
}
