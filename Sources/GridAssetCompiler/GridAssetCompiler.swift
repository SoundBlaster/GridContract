import Darwin
import Foundation
import GridAtlasSyntax
import GridContracts

@main
enum GridAssetCompiler {
    static func main() {
        let arguments = CommandLine.arguments
        guard arguments.count == 4 else {
            fail("Usage: GridAssetCompiler <source.atlas.swift> <tiles-directory> <output.png>",
                 at: arguments[0])
        }

        let sourceFile = URL(fileURLWithPath: arguments[1])
        let directory = URL(fileURLWithPath: arguments[2], isDirectory: true)
        let output = URL(fileURLWithPath: arguments[3])
        do {
            let source = try String(contentsOf: sourceFile, encoding: .utf8)
            let (keys, grid) = try AtlasSource.parse(source)
            try PNGAtlasBuilder.build(keys: keys, grid: grid, from: directory, to: output)
        } catch let error as PNGAtlasError {
            fail(error.localizedDescription, at: (error.file ?? sourceFile).path)
        } catch let error as CocoaError {
            fail(error.localizedDescription, at: error.filePath ?? sourceFile.path)
        } catch {
            fail(String(describing: error), at: sourceFile.path)
        }
    }

    private static func fail(_ message: String, at path: String) -> Never {
        FileHandle.standardError.write(Data("\(path):1: error: \(message)\n".utf8))
        exit(EXIT_FAILURE)
    }
}
