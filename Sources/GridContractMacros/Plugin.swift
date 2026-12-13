import GridAtlasSyntax
import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

@main
struct Plugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [TextureAtlasMacro.self, GPURecordMacro.self]
}

private func visibility(_ declaration: some DeclGroupSyntax) -> String {
    declaration.modifiers.contains { $0.name.text == "public" } ? "public " : ""
}

struct TextureAtlasMacro: MemberMacro, ExtensionMacro {
    static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax,
                          providingExtensionsOf type: some TypeSyntaxProtocol,
                          conformingTo protocols: [TypeSyntax],
                          in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] {
        [try ExtensionDeclSyntax("extension \(type): GridContracts.AtlasLayout {}")]
    }

    static func expansion(of node: AttributeSyntax, providingMembersOf declaration: some DeclGroupSyntax,
                          conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [DeclSyntax] {
        let names: [String]
        let grid: SIMD2<Int>
        do {
            (names, _, grid) = try AtlasSource.parse(declaration: declaration, attribute: node)
        } catch {
            throw MacroExpansionErrorMessage(String(describing: error))
        }

        let access = visibility(declaration)
        let order = names.map { ".\($0)" }.joined(separator: ", ")
        let indices = names.enumerated().map { "case .\($1): return \($0)" }.joined(separator: "\n")
        return [
            DeclSyntax(stringLiteral: "\(access)static var atlasOrder: [Self] { [\(order)] }"),
            DeclSyntax(stringLiteral: "\(access)static var atlasSize: SIMD2<Int> { [\(grid.x), \(grid.y)] }"),
            DeclSyntax(stringLiteral: "\(access)var typeID: UInt8 { switch self { \(indices) } }")
        ]
    }
}

struct GPURecordMacro: MemberMacro {
    static func expansion(of node: AttributeSyntax, providingMembersOf declaration: some DeclGroupSyntax,
                          conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [DeclSyntax] {
        guard let record = declaration.as(StructDeclSyntax.self),
              case .argumentList(let args) = node.arguments, args.count == 5,
              let format = args.first?.expression.as(MemberAccessExprSyntax.self)?.declName.baseName.text,
              ["rgba8Unorm", "rgba32Float"].contains(format)
        else { throw MacroExpansionErrorMessage("Use @GPURecord(.rgba8Unorm, ...) or .rgba32Float on a struct") }

        let fields = record.memberBlock.members.compactMap { $0.decl.as(VariableDeclSyntax.self) }
            .filter { !$0.modifiers.contains { $0.name.text == "static" } }
            .flatMap { $0.bindings.compactMap { $0.pattern.as(IdentifierPatternSyntax.self)?.identifier.text } }
        let channels = args.dropFirst().compactMap { arg -> String? in
            guard let literal = arg.expression.as(StringLiteralExprSyntax.self), literal.segments.count == 1
            else { return nil }
            return literal.segments.first?.as(StringSegmentSyntax.self)?.content.text
        }
        guard Set(channels).count == 4, Set(channels).isSubset(of: Set(fields)) else {
            throw MacroExpansionErrorMessage("Specify four distinct instance field names in RGBA order")
        }
        let scalar = format == "rgba8Unorm" ? "UInt8" : "Float"
        let values = channels.map { "self.\($0)" }.joined(separator: ", ")
        let fieldsMSL = channels.map { String(reflecting: $0) }.joined(separator: ", ")
        let name = String(reflecting: record.name.text)
        let access = visibility(record)
        return [
            DeclSyntax(stringLiteral: """
            \(access)static var metalRecord: GridContracts.MetalHeader.Record {
                .init(name: \(name), format: .\(format), channels: (\(fieldsMSL)))
            }
            """),
            DeclSyntax(stringLiteral: "\(access)static var gpuFormat: GridContracts.PixelFormat { .\(format) }"),
            DeclSyntax(stringLiteral: "\(access)var gpuTexel: SIMD4<\(scalar)> { SIMD4<\(scalar)>(\(values)) }")
        ]
    }
}
