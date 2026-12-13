import Foundation
import PackagePlugin

@main
struct GridBuildPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
        guard let target = target as? SourceModuleTarget else { return [] }
        return commands(for: target.sourceFiles, in: context.pluginWorkDirectoryURL,
                        executable: try context.tool(named: "GridAssetCompiler").url)
    }

    private func commands(for files: FileList, in workDirectory: URL, executable: URL) -> [Command] {
        let suffix = ".atlas.swift"
        let sources = files.filter { $0.type == .source && $0.url.lastPathComponent.hasSuffix(suffix) }
            .map(\.url)
            .sorted { $0.path < $1.path }
        var sourcesByStem: [String: URL] = [:]

        return sources.compactMap { source in
            let stem = String(source.lastPathComponent.dropLast(suffix.count))
            guard !stem.isEmpty, !stem.hasPrefix(".") else {
                Diagnostics.error("Use a visible, nonempty atlas filename stem.", file: source.path, line: 1)
                return nil
            }

            let outputKey = stem.precomposedStringWithCanonicalMapping
                .folding(options: .caseInsensitive, locale: Locale(identifier: "en_US_POSIX"))
            if let previous = sourcesByStem[outputKey] {
                Diagnostics.error("Atlas output \(stem).png conflicts with \(previous.path). Use a unique stem within the target.",
                                  file: source.path, line: 1)
                return nil
            }
            sourcesByStem[outputKey] = source

            let directory = source.deletingLastPathComponent().appendingPathComponent(stem, isDirectory: true)
            let output = workDirectory.appendingPathComponent(stem + ".png")
            do {
                let tiles = try FileManager.default.contentsOfDirectory(atPath: directory.path)
                    .filter { !$0.hasPrefix(".") && $0.lowercased().hasSuffix(".png") }
                    .sorted()
                    .map { directory.appendingPathComponent($0) }
                return .buildCommand(
                    displayName: "Pack \(stem) PNG atlas",
                    executable: executable,
                    arguments: [source.path, directory.path, output.path],
                    inputFiles: [source, directory] + tiles,
                    outputFiles: [output]
                )
            } catch {
                Diagnostics.error("Cannot read sibling atlas directory \(directory.path). \(error.localizedDescription)",
                                  file: source.path, line: 1)
                return nil
            }
        }
    }
}

#if canImport(XcodeProjectPlugin)
import XcodeProjectPlugin

extension GridBuildPlugin: XcodeBuildToolPlugin {
    func createBuildCommands(context: XcodePluginContext, target: XcodeTarget) throws -> [Command] {
        commands(for: target.inputFiles, in: context.pluginWorkDirectoryURL,
                 executable: try context.tool(named: "GridAssetCompiler").url)
    }
}
#endif
