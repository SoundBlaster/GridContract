import SwiftParser
import SwiftSyntax

public enum AtlasSource {
    public static func parse(_ source: String) throws -> (keys: [String], grid: SIMD2<Int>) {
        let file = Parser.parse(source: source)
        guard !file.hasError else { throw AtlasDiagnostic("Invalid Swift syntax in atlas source") }

        let visitor = AttributeVisitor(viewMode: .sourceAccurate)
        visitor.walk(file)
        guard visitor.attributes.count == 1, let attribute = visitor.attributes.first else {
            throw AtlasDiagnostic("Atlas source requires exactly one @TextureAtlas declaration")
        }
        let ancestors = sequence(first: Syntax(attribute), next: { $0.parent })
        if ancestors.contains(where: { $0.is(IfConfigDeclSyntax.self) }) {
            throw AtlasDiagnostic("@TextureAtlas cannot be conditional")
        }
        guard let declaration = attribute.parent?.parent?.as(DeclSyntax.self),
              declaration.parent?.parent?.id == file.statements.id
        else { throw AtlasDiagnostic("@TextureAtlas must annotate a top-level declaration") }

        let (_, keys, grid) = try parse(declaration: declaration, attribute: attribute)
        return (keys, grid)
    }

    package static func parse(
        declaration: some DeclSyntaxProtocol,
        attribute: AttributeSyntax
    ) throws -> (names: [String], keys: [String], grid: SIMD2<Int>) {
        guard let atlas = declaration.as(EnumDeclSyntax.self),
              atlas.inheritanceClause?.inheritedTypes.first?.type.trimmedDescription == "String"
        else { throw AtlasDiagnostic("@TextureAtlas requires a String enum") }

        var names: [String] = []
        var keys: [String] = []
        var seenNames: Set<String> = []
        var seenKeys: Set<String> = []
        for member in atlas.memberBlock.members {
            if member.decl.is(IfConfigDeclSyntax.self) {
                throw AtlasDiagnostic("Conditional atlas members are unsupported because case order must be identical on every platform")
            }
            guard let cases = member.decl.as(EnumCaseDeclSyntax.self) else { continue }
            if cases.attributes.contains(where: { $0.is(IfConfigDeclSyntax.self) }) {
                throw AtlasDiagnostic("Conditional attributes on atlas cases are unsupported")
            }
            for element in cases.elements {
                let name = element.name.text
                let identifier = name.hasPrefix("`") && name.hasSuffix("`") ? String(name.dropFirst().dropLast()) : name
                guard seenNames.insert(identifier).inserted else {
                    throw AtlasDiagnostic("Duplicate atlas case name: \(identifier)")
                }
                guard element.parameterClause == nil else {
                    throw AtlasDiagnostic("Atlas case \(identifier) cannot have associated values")
                }
                let key: String
                if let rawValue = element.rawValue {
                    guard let value = rawValue.value.as(StringLiteralExprSyntax.self)?.representedLiteralValue else {
                        throw AtlasDiagnostic("Atlas case \(identifier) requires a string literal raw value without interpolation")
                    }
                    key = value
                } else {
                    key = identifier
                }
                guard seenKeys.insert(key).inserted else {
                    throw AtlasDiagnostic("Duplicate atlas raw key: \(String(reflecting: key))")
                }
                names.append(name)
                keys.append(key)
            }
        }
        let grid = try grid(for: names.count, attribute: attribute)
        return (names, keys, grid)
    }

    private static func grid(for count: Int, attribute: AttributeSyntax) throws -> SIMD2<Int> {
        if let arguments = attribute.arguments {
            guard case .argumentList(let args) = arguments else {
                throw AtlasDiagnostic("Use @TextureAtlas(columns:rows:) with positive integer literals")
            }
            if !args.isEmpty {
                guard args.count == 2, let first = args.first, let last = args.last,
                      first.label?.text == "columns", last.label?.text == "rows",
                      let columns = first.expression.as(IntegerLiteralExprSyntax.self).flatMap({ Int($0.literal.text) }),
                      let rows = last.expression.as(IntegerLiteralExprSyntax.self).flatMap({ Int($0.literal.text) }),
                      (1...256).contains(columns), (1...256).contains(rows), columns * rows <= 256
                else { throw AtlasDiagnostic("Use positive integer literals for columns and rows in a grid of at most 256 tiles") }
                guard count == columns * rows else {
                    throw AtlasDiagnostic("Atlas requires \(columns * rows) cases, found \(count)")
                }
                return SIMD2(columns, rows)
            }
        }

        guard (1...256).contains(count) else {
            throw AtlasDiagnostic("@TextureAtlas requires 1 to 256 cases, found \(count)")
        }
        // Prefer the shortest perimeter in tile units, then fewer unused slots.
        // Only consider landscape and square grids to break orientation ties.
        var best = SIMD2(count, 1)
        for rows in 1...count {
            let columns = (count + rows - 1) / rows
            if columns < rows { break }
            if (columns + rows, columns * rows) < (best.x + best.y, best.x * best.y) {
                best = SIMD2(columns, rows)
            }
        }
        return best
    }
}

private struct AtlasDiagnostic: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}

private final class AttributeVisitor: SyntaxVisitor {
    private(set) var attributes: [AttributeSyntax] = []

    override func visit(_ node: AttributeSyntax) -> SyntaxVisitorContinueKind {
        let name = node.attributeName
        if name.as(IdentifierTypeSyntax.self)?.name.text == "TextureAtlas" {
            attributes.append(node)
        } else if let member = name.as(MemberTypeSyntax.self),
                  member.baseType.as(IdentifierTypeSyntax.self)?.name.text == "GridContracts",
                  member.name.text == "TextureAtlas" {
            attributes.append(node)
        }
        return .visitChildren
    }
}
