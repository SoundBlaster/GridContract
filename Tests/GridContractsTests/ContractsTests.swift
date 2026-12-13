import GridContracts
import Metal
import Testing

@TextureAtlas
private enum Plant: String {
    case poppy, daisy, lavender, gentian
    case cornflower, dandelion, columbine, foxglove
}

@TextureAtlas
private enum ExpandedPlant: String {
    case poppy, daisy, lavender, gentian
    case cornflower, dandelion, columbine, foxglove, iris
}

@TextureAtlas
private enum Single: String { case one }

@TextureAtlas(columns: 1, rows: 2)
private enum Vertical: String { case top, bottom }

@Test func appendingNinthTileReflowsUVsAndKeepsIDs() {
    #expect(Single.atlasSize == [1, 1])
    #expect(Vertical.atlasSize == [1, 2])
    #expect(Plant.atlasSize == [4, 2])
    #expect(ExpandedPlant.atlasSize == [3, 3])
    for plant in Plant.atlasOrder {
        #expect(ExpandedPlant(rawValue: plant.rawValue)?.typeID == plant.typeID)
    }
    let step: Float = 1 / 3
    #expect(ExpandedPlant.cornflower.uvRect == [step, step, step, step])
    #expect(ExpandedPlant.iris.typeID == 8)
    #expect(ExpandedPlant.iris.uvRect == [2 * step, 2 * step, step, step])
}

@GPURecord(.rgba8Unorm, "type", "growth", "count", "seed")
private struct Cell {
    let seed: UInt8
    let type: UInt8
    let growth: UInt8
    let count: UInt8
}

@GPURecord(.rgba32Float, "x", "z", "rate", "phase")
private struct School {
    let rate: Float
    let phase: Float
    let x: Float
    let z: Float
}

@Test func rowMajorAtlas() throws {
    #expect(Plant.cornflower.typeID == 4)
    #expect(Plant.cornflower.uvRect == SIMD4<Float>(0, 0.5, 0.25, 0.5))
    #expect(Plant.foxglove.uvRect == SIMD4<Float>(0.75, 0.5, 0.25, 0.5))
    #expect(Plant.atlasOrder.map(\.typeID) == Array(UInt8(0)...7))
    let assets = Dictionary(uniqueKeysWithValues: Plant.atlasOrder.reversed().map { ($0, $0.rawValue) })
    #expect(try Plant.orderedTiles(assets)[4] == "cornflower")
    #expect(throws: AtlasError.missingTile("daisy")) {
        try Plant.orderedTiles(assets.filter { $0.key != .daisy })
    }
}

@Test func channelOrderIsIndependentOfSwiftStorage() {
    let cell = Cell(seed: 197, type: Plant.cornflower.typeID, growth: 128, count: 22)
    let school = School(rate: -0.5, phase: 2, x: -3.75, z: 1)
    #expect(cell.gpuTexel == SIMD4<UInt8>(4, 128, 22, 197))
    #expect(school.gpuTexel == SIMD4<Float>(-3.75, 1, -0.5, 2))
    #expect(Cell.gpuFormat == .rgba8Unorm)
    #expect(School.gpuFormat == .rgba32Float)
    #expect(MemoryLayout.size(ofValue: cell.gpuTexel) == 4)
    #expect(MemoryLayout.size(ofValue: school.gpuTexel) == 16)
}

// Both wire orders differ from the original fixtures. Shader code below
// knows only field names, including numbers crossing the UNorm midpoint.
@GPURecord(.rgba8Unorm, "seed", "count", "type", "growth")
private struct ShuffledCell {
    let type, growth, count, seed: UInt8
}

@GPURecord(.rgba32Float, "phase", "rate", "z", "x")
private struct ShuffledSchool {
    let x, z, rate, phase: Float
}

@Test func generatedMetalFollowsReorderedChannels() throws {
    let device = try #require(MTLCreateSystemDefaultDevice())
    let header = try MetalHeader.render([ShuffledCell.metalRecord, ShuffledSchool.metalRecord])
    let source = header + """

    using namespace metal;
    kernel void readGrid(texture2d<float, access::read> cells [[texture(0)]],
                         texture2d<float, access::read> schools [[texture(1)]],
                         device float4 *output [[buffer(0)]]) {
        auto c = grid::decodeShuffledCell(cells.read(uint2(0)));
        auto s = grid::decodeShuffledSchool(schools.read(uint2(1, 0)));
        output[0] = float4(c.type, c.growth, c.count, c.seed);
        output[1] = float4(s.x, s.z, s.rate, s.phase);
    }
    """
    let library = try device.makeLibrary(source: source, options: nil)
    let cell = ShuffledCell(type: 4, growth: 128, count: 22, seed: 197)
    let school = ShuffledSchool(x: -3.75, z: 1, rate: -0.5, phase: 2)
    #expect(cell.gpuTexel == SIMD4<UInt8>(197, 22, 4, 128))
    #expect(school.gpuTexel == SIMD4<Float>(2, -0.5, 1, -3.75))
    try readBack(device: device, library: library, cell: cell.gpuTexel, school: school.gpuTexel)
}

@Test func duplicateMetalTypesAreRejected() {
    #expect(throws: MetalHeader.Failure.duplicateRecord("Cell")) {
        try MetalHeader.render([Cell.metalRecord, Cell.metalRecord])
    }
}

@Test func invalidManualRecordsCannotEmitMalformedFields() {
    let duplicate = MetalHeader.Record(name: "Fish", format: .rgba32Float,
                                      channels: ("x", "z", "rate", "rate"))
    #expect(throws: MetalHeader.Failure.duplicateChannel("rate")) {
        try MetalHeader.render([duplicate])
    }
    let invalid = MetalHeader.Record(name: "Fish", format: .rgba32Float,
                                    channels: ("x", "z", "rate", "bad field"))
    #expect(throws: MetalHeader.Failure.invalidIdentifier("bad field")) {
        try MetalHeader.render([invalid])
    }
}

@Test func metalReadsBothTexelFormats() throws {
    let device = try #require(MTLCreateSystemDefaultDevice())
    let library = try device.makeDefaultLibrary(bundle: .module)
    let cell = Cell(seed: 197, type: Plant.cornflower.typeID, growth: 128, count: 22)
    let school = School(rate: -0.5, phase: 2, x: -3.75, z: 1)
    try readBack(device: device, library: library, cell: cell.gpuTexel, school: school.gpuTexel)
}

private func readBack(device: MTLDevice, library: MTLLibrary, cell: SIMD4<UInt8>,
                      school: SIMD4<Float>) throws {
    let function = try #require(library.makeFunction(name: "readGrid"))
    let pipeline = try device.makeComputePipelineState(function: function)
    let queue = try #require(device.makeCommandQueue())
    let command = try #require(queue.makeCommandBuffer())

    func texture<T>(_ values: [T], _ format: MTLPixelFormat) throws -> MTLTexture {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format,
            width: values.count, height: 1, mipmapped: false)
        descriptor.storageMode = .shared
        let result = try #require(device.makeTexture(descriptor: descriptor))
        values.withUnsafeBytes {
            result.replace(region: MTLRegionMake2D(0, 0, values.count, 1),
                           mipmapLevel: 0, withBytes: $0.baseAddress!, bytesPerRow: $0.count)
        }
        return result
    }

    let cells = try texture([cell], Cell.gpuFormat)
    let schools = try texture([.zero, school], School.gpuFormat)
    let output = try #require(device.makeBuffer(length: 32, options: .storageModeShared))
    let encoder = try #require(command.makeComputeCommandEncoder())
    encoder.setComputePipelineState(pipeline)
    encoder.setTexture(cells, index: 0)
    encoder.setTexture(schools, index: 1)
    encoder.setBuffer(output, offset: 0, index: 0)
    let one = MTLSize(width: 1, height: 1, depth: 1)
    encoder.dispatchThreadgroups(one, threadsPerThreadgroup: one)
    encoder.endEncoding()
    command.commit()
    command.waitUntilCompleted()
    try #require(command.status == .completed)
    let result = output.contents().bindMemory(to: SIMD4<Float>.self, capacity: 2)
    #expect(result[0] == SIMD4<Float>(4, 128, 22, 197))
    #expect(result[1] == SIMD4<Float>(-3.75, 1, -0.5, 2))
}

@Test func pixelRowsStayInsideTheirTiles() throws {
    let tiles = Dictionary(uniqueKeysWithValues: Plant.atlasOrder.map { plant in
        (plant, [plant.typeID, plant.typeID + 10, plant.typeID + 20, plant.typeID + 30])
    })
    let pixels = try Plant.packAtlas(tiles, width: 2, height: 2)
    #expect(pixels == [0,10,1,11,2,12,3,13, 20,30,21,31,22,32,23,33,
                       4,14,5,15,6,16,7,17, 24,34,25,35,26,36,27,37])
    var invalid = tiles
    invalid[.poppy] = [1]
    #expect(throws: AtlasError.invalidTile("poppy")) {
        try Plant.packAtlas(invalid, width: 2, height: 2)
    }
    #expect(throws: AtlasError.invalidSize) {
        try Plant.packAtlas(tiles, width: Int.max, height: 2)
    }
}

#if GRID_CONTRACT_DIAGNOSTICS
// Intentionally invalid declarations for checking diagnostics in Xcode.
@TextureAtlas(columns: 4, rows: 2)
private enum Incomplete: String { case onlyOne }
@TextureAtlas(columns: 17, rows: 16)
private enum Overflow: String { case onlyOne }
@GPURecord(.rgba32Float, "x", "z", "rate", "rate")
private struct Duplicated { let x, z, rate, phase: Float }
@GPURecord(.rgba8Unorm, "x", "z", "rate", "missing")
private struct Missing { let x, z, rate, phase: UInt8 }

private func forceExpansion() {
    _ = Incomplete.atlasOrder
    _ = Overflow.atlasOrder
}
#endif
