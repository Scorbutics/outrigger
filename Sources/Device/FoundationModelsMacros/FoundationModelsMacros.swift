// FoundationModels' macros on Linux, written from Apple's documentation of what they add. `@Generable` gives a structure its schema,
// its way from and to generated content, and a partly generated form with every property optional; an enumeration of plain cases its
// cases' names. `@Guide` only describes, and expands to nothing.
import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

@main
struct FoundationModelsMacrosPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [GenerableMacro.self, GuideMacro.self]
}

public struct GuideMacro: PeerMacro {
    public static func expansion(of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [DeclSyntax] { [] }
}

public struct GenerableMacro {}

private struct Property {
    var name: String, type: String, isOptional: Bool
    var key: String { name.replacing("`", with: "") }
}

private func properties(_ declaration: some DeclGroupSyntax) -> [Property] {
    declaration.memberBlock.members.compactMap { $0.decl.as(VariableDeclSyntax.self) }.flatMap { variable -> [Property] in
        guard !variable.modifiers.contains(where: { ["static", "lazy"].contains($0.name.text) }) else { return [] }
        let isConstant = variable.bindingSpecifier.tokenKind == .keyword(.let)
        return variable.bindings.compactMap { binding in
            guard let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text, let type = binding.typeAnnotation?.type,
                  binding.accessorBlock == nil, !(isConstant && binding.initializer != nil) else { return nil }
            if let wrapped = type.as(OptionalTypeSyntax.self)?.wrappedType { return Property(name: name, type: wrapped.trimmedDescription, isOptional: true) }
            return Property(name: name, type: type.trimmedDescription, isOptional: false)
        }
    }
}

private func access(_ declaration: some DeclGroupSyntax) -> String {
    for modifier in declaration.modifiers where ["public", "package", "open"].contains(modifier.name.text) { return modifier.name.text == "package" ? "package " : "public " }
    return ""
}

extension GenerableMacro: MemberMacro {
    public static func expansion(of node: AttributeSyntax, providingMembersOf declaration: some DeclGroupSyntax, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [DeclSyntax] {
        let access = access(declaration)
        if let list = declaration.as(EnumDeclSyntax.self) {
            let cases = list.memberBlock.members.compactMap { $0.decl.as(EnumCaseDeclSyntax.self) }.flatMap(\.elements).filter { $0.parameterClause == nil }.map(\.name.text)
            let names = cases.map { ($0, $0.replacing("`", with: "")) }
            return [
                """
                nonisolated \(raw: access)init(_ content: FoundationModels.GeneratedContent) throws {
                    switch try content.value(String.self) {
                    \(raw: names.map { "case \"\($0.1)\": self = .\($0.0)" }.joined(separator: "\n    "))
                    case let other: throw FoundationModels.LanguageModelSession.GenerationError.decodingFailure(.init(debugDescription: other))
                    }
                }
                """,
                """
                nonisolated \(raw: access)var generatedContent: FoundationModels.GeneratedContent {
                    switch self {
                    \(raw: names.map { "case .\($0.0): \"\($0.1)\".generatedContent" }.joined(separator: "\n    "))
                    \(raw: cases.count == list.memberBlock.members.compactMap { $0.decl.as(EnumCaseDeclSyntax.self) }.flatMap(\.elements).count ? "" : "default: .init(kind: .null)")
                    }
                }
                """,
                "nonisolated \(raw: access)static var generationSchema: FoundationModels.GenerationSchema { .init(type: Self.self, anyOf: [\(raw: names.map { "\"\($0.1)\"" }.joined(separator: ", "))] as [String]) }",
            ]
        }
        let all = properties(declaration)
        func partly(_ p: Property) -> String { "self.\(p.name) = try content.value(\(p.type).PartiallyGenerated?.self, forProperty: \"\(p.key)\")" }
        return [
            """
            nonisolated \(raw: access)var generatedContent: FoundationModels.GeneratedContent {
                .init(properties: [\(raw: all.isEmpty ? ":" : all.map { "\"\($0.key)\": \($0.name)" }.joined(separator: ", "))])
            }
            """,
            "nonisolated \(raw: access)static var generationSchema: FoundationModels.GenerationSchema { .init(type: Self.self, properties: [\(raw: all.map { ".init(name: \"\($0.key)\", type: \($0.type).self)" }.joined(separator: ", "))]) }",
            """
            nonisolated \(raw: access)struct PartiallyGenerated: Identifiable, FoundationModels.ConvertibleFromGeneratedContent {
                \(raw: access)var id: FoundationModels.GenerationID
                \(raw: all.filter { $0.key != "id" }.map { "\(access)var \($0.name): \($0.type).PartiallyGenerated?" }.joined(separator: "\n    "))
                \(raw: access)init(_ content: FoundationModels.GeneratedContent) throws {
                    self.id = content.id ?? .init()
                    \(raw: all.filter { $0.key != "id" }.map(partly).joined(separator: "\n        "))
                }
            }
            """,
        ]
    }
}

extension GenerableMacro: ExtensionMacro {
    public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] {
        guard !declaration.is(EnumDeclSyntax.self) else { return [try ExtensionDeclSyntax("nonisolated extension \(type.trimmed): FoundationModels.Generable {}")] }
        // (In the extension, so that the structure keeps the memberwise initializer its program uses.)
        func read(_ p: Property) -> String { p.isOptional ? "self.\(p.name) = try content.value(\(p.type)?.self, forProperty: \"\(p.key)\")" : "self.\(p.name) = try content.value(\(p.type).self, forProperty: \"\(p.key)\")" }
        return [
            try ExtensionDeclSyntax(
                """
                nonisolated extension \(type.trimmed): FoundationModels.Generable {
                    \(raw: access(declaration))init(_ content: FoundationModels.GeneratedContent) throws {
                        \(raw: properties(declaration).map(read).joined(separator: "\n        "))
                    }
                }
                """
            )
        ]
    }
}
