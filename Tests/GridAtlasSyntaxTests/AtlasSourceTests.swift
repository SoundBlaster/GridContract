import GridAtlasSyntax
import Testing

@Test func readsPlantAndFishAtlasGrids() throws {
    let plant = try AtlasSource.parse("""
        import GridContracts

        @TextureAtlas
        enum Plant: String {
            case poppy, daisy, lavender, gentian
            case cornflower, dandelion, columbine, foxglove
        }
        """)
    #expect(plant.keys == ["poppy", "daisy", "lavender", "gentian", "cornflower", "dandelion", "columbine", "foxglove"])
    #expect(plant.grid == SIMD2(4, 2))

    let fish = try AtlasSource.parse("""
        import GridContracts

        @TextureAtlas
        enum FishSkin: String {
            case kohaku, ogon, showa, asagi, tancho
        }
        """)
    #expect(fish.keys == ["kohaku", "ogon", "showa", "asagi", "tancho"])
    #expect(fish.grid == SIMD2(3, 2))
}

@Test func readsGroupedRawKeysAndExplicitGrid() throws {
    let atlas = try AtlasSource.parse(##"""
        import GridContracts

        @TextureAtlas(columns: 2, rows: 3)
        public enum Tile: String {
            // The case order defines the tile index.
            case sun = "yellow sun", leaf
            case `default` /* an escaped case identifier */, café
            case light = "\u{2600}", wave = #"wave\path"#
        }
        """##)
    #expect(atlas.keys == ["yellow sun", "leaf", "default", "café", "☀", #"wave\path"#])
    #expect(atlas.grid == SIMD2(2, 3))
}

@Test(arguments: [
    ("enum Tile: String { case sun }", "@TextureAtlas"),
    ("@TextureAtlas enum Tile: Int { case sun }", "String enum"),
    ("struct Container { @TextureAtlas enum Tile: String { case sun } }", "top-level"),
    ("@TextureAtlas enum Tile: String { case sun }; @TextureAtlas enum Other: String { case leaf }", "one"),
    ("@TextureAtlas @TextureAtlas enum Tile: String { case sun }", "one"),
    ("@TextureAtlas enum Tile: String { case sun, sun }", "duplicate"),
    ("@TextureAtlas enum Tile: String { case sun, leaf = \"sun\" }", "duplicate"),
    ("@TextureAtlas enum Tile: String { case sun(Int) }", "associated"),
    (#"@TextureAtlas enum Tile: String { case sun = "\(prefix)" }"#, "literal"),
    ("@TextureAtlas(columns: 2, rows: 2) enum Tile: String { case sun }", "requires 4 cases"),
    ("@TextureAtlas(columns: 0, rows: 2) enum Tile: String { case sun }", "positive integer"),
    ("@TextureAtlas(rows: 1, columns: 1) enum Tile: String { case sun }", "columns"),
    ("@TextureAtlas enum Tile: String { case sun", "syntax"),
    ("@TextureAtlas enum Tile: String {}", "1 to 256"),
])
func rejectsInvalidAtlas(_ source: String, _ diagnostic: String) {
    do {
        _ = try AtlasSource.parse(source)
        Issue.record("Expected a diagnostic containing \(diagnostic)")
    } catch {
        #expect(String(describing: error).lowercased().contains(diagnostic.lowercased()))
    }
}

@Test func rejectsConditionalAtlasDeclarationsAndCases() {
    let sources = [
        """
        #if os(macOS)
        @TextureAtlas enum Tile: String { case sun }
        #endif
        """,
        """
        @TextureAtlas enum Tile: String {
            case sun
            #if os(macOS)
            case leaf
            #endif
        }
        """,
    ]
    for source in sources {
        do {
            _ = try AtlasSource.parse(source)
            Issue.record("Expected a conditional atlas diagnostic")
        } catch {
            #expect(String(describing: error).lowercased().contains("conditional"))
        }
    }
}
