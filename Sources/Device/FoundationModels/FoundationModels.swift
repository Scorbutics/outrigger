// FoundationModels (iOS 26), by its public documentation: the language model an iPhone has. There is none on this device, and it
// says so as an iPhone without Apple Intelligence does: `availability` is `.unavailable(.deviceNotEligible)`, and a session that is
// asked all the same throws `GenerationError.assetsUnavailable`. What an app describes to the model (`@Generable`, `@Guide`, tools,
// instructions) compiles and holds its values.
import Foundation
import Observation

// MARK: - The model

public final class SystemLanguageModel: Observable, Sendable {
    public static let `default` = SystemLanguageModel()

    public struct UseCase: Equatable, Sendable {
        var name: String
        public static let general = UseCase(name: "general")
        public static let contentTagging = UseCase(name: "contentTagging")
    }

    public struct Guardrails: Sendable {
        public static let `default` = Guardrails()
        public static let permissiveContentTransformations = Guardrails()
    }

    @frozen public enum Availability: Equatable, Sendable {
        public enum UnavailableReason: Equatable, Sendable { case deviceNotEligible, appleIntelligenceNotEnabled, modelNotReady }
        case available
        case unavailable(UnavailableReason)
    }

    public struct Adapter: Sendable {
        public init(name: String) throws { throw LanguageModelSession.GenerationError.assetsUnavailable(.none) }
        public init(fileURL: URL) throws { throw LanguageModelSession.GenerationError.assetsUnavailable(.none) }
    }

    public convenience init(useCase: UseCase = .general, guardrails: Guardrails = .default) { self.init() }
    public convenience init(adapter: Adapter, guardrails: Guardrails = .default) { self.init() }
    init() {}

    public var availability: Availability { .unavailable(.deviceNotEligible) }
    public var isAvailable: Bool { availability == .available }
    public var supportedLanguages: Set<Locale.Language> { [] }
    public var contextSize: Int { 4096 }
    public func supportsLocale(_ locale: Locale = .current) -> Bool { false }
}

// MARK: - What is generated

public struct GenerationID: Hashable, Sendable {
    var id = UUID()
    public init() {}
}

public struct GeneratedContent: Equatable, Sendable, CustomDebugStringConvertible, ConvertibleFromGeneratedContent, ConvertibleToGeneratedContent, Generable {
    public enum Kind: Equatable, Sendable {
        case null, bool(Bool), number(Double), string(String), array([GeneratedContent]), structure(properties: [String: GeneratedContent], orderedKeys: [String])
    }

    public var kind: Kind
    public var id: GenerationID?
    public var isComplete = true

    public init(kind: Kind, id: GenerationID? = nil) { self.kind = kind; self.id = id }
    public init(_ content: GeneratedContent) throws { self = content }
    public init(_ value: some ConvertibleToGeneratedContent) { self = value.generatedContent }
    public init(properties: KeyValuePairs<String, any ConvertibleToGeneratedContent>, id: GenerationID? = nil) {
        self.init(kind: .structure(properties: Dictionary(properties.map { ($0.key, $0.value.generatedContent) }, uniquingKeysWith: { $1 }), orderedKeys: properties.map(\.key)), id: id)
    }
    public init(json: String) throws {
        func of(_ value: Any) -> GeneratedContent {
            switch value {
            case let v as Bool where type(of: value) == Bool.self: .init(kind: .bool(v))
            case let v as String: .init(kind: .string(v))
            case let v as [Any]: .init(kind: .array(v.map(of)))
            case let v as [String: Any]: .init(kind: .structure(properties: v.mapValues(of), orderedKeys: v.keys.sorted()))
            case let v as NSNumber: .init(kind: .number(v.doubleValue))
            default: .init(kind: .null)
            }
        }
        self = of(try JSONSerialization.jsonObject(with: Data(json.utf8), options: .fragmentsAllowed))
    }

    public var generatedContent: GeneratedContent { self }
    public static var generationSchema: GenerationSchema { GenerationSchema(type: GeneratedContent.self, properties: []) }

    public func value<Value: ConvertibleFromGeneratedContent>(_ type: Value.Type = Value.self) throws -> Value { try Value(self) }
    public func value<Value: ConvertibleFromGeneratedContent>(_ type: Value.Type = Value.self, forProperty name: String) throws -> Value {
        guard case let .structure(properties, _) = kind, let content = properties[name] else { throw LanguageModelSession.GenerationError.decodingFailure(.init(debugDescription: "no \(name)")) }
        return try Value(content)
    }
    public func value<Value: ConvertibleFromGeneratedContent>(_ type: Value?.Type = Value?.self, forProperty name: String) throws -> Value? {
        guard case let .structure(properties, _) = kind, let content = properties[name], content.kind != .null else { return nil }
        return try Value(content)
    }

    public var jsonString: String {
        switch kind {
        case .null: "null"
        case let .bool(v): "\(v)"
        case let .number(v): v == v.rounded() && abs(v) < 1e15 ? "\(Int(v))" : "\(v)"
        case let .string(v): String(data: (try? JSONEncoder().encode(v)) ?? Data(), encoding: .utf8) ?? "\"\""
        case let .array(v): "[" + v.map(\.jsonString).joined(separator: ", ") + "]"
        case let .structure(properties, keys): "{" + keys.map { "\"\($0)\": \(properties[$0]?.jsonString ?? "null")" }.joined(separator: ", ") + "}"
        }
    }
    public var debugDescription: String { jsonString }
}

public protocol ConvertibleFromGeneratedContent: SendableMetatype { init(_ content: GeneratedContent) throws }
public protocol ConvertibleToGeneratedContent: InstructionsRepresentable, PromptRepresentable { var generatedContent: GeneratedContent { get } }

public extension ConvertibleToGeneratedContent {
    var instructionsRepresentation: Instructions { Instructions(text: generatedContent.jsonString) }
    var promptRepresentation: Prompt { Prompt(text: generatedContent.jsonString) }
}

/// What the model can be asked to make.
public protocol Generable: ConvertibleFromGeneratedContent, ConvertibleToGeneratedContent {
    associatedtype PartiallyGenerated: ConvertibleFromGeneratedContent = Self
    static var generationSchema: GenerationSchema { get }
}

public extension Generable {
    func asPartiallyGenerated() -> PartiallyGenerated where PartiallyGenerated == Self { self }
    func asPartiallyGenerated() throws -> PartiallyGenerated { try PartiallyGenerated(generatedContent) }
}

private func wrong(_ type: Any.Type, _ content: GeneratedContent) -> LanguageModelSession.GenerationError { .decodingFailure(.init(debugDescription: "\(content.jsonString) is no \(type)")) }

extension String: Generable {
    public init(_ content: GeneratedContent) throws { guard case let .string(v) = content.kind else { throw wrong(Self.self, content) }; self = v }
    public var generatedContent: GeneratedContent { .init(kind: .string(self)) }
    public static var generationSchema: GenerationSchema { .init(type: Self.self, properties: []) }
    public var instructionsRepresentation: Instructions { Instructions(text: self) }
    public var promptRepresentation: Prompt { Prompt(text: self) }
}
extension Bool: Generable {
    public init(_ content: GeneratedContent) throws { guard case let .bool(v) = content.kind else { throw wrong(Self.self, content) }; self = v }
    public var generatedContent: GeneratedContent { .init(kind: .bool(self)) }
    public static var generationSchema: GenerationSchema { .init(type: Self.self, properties: []) }
}
extension Int: Generable {
    public init(_ content: GeneratedContent) throws { guard case let .number(v) = content.kind, let i = Int(exactly: v) else { throw wrong(Self.self, content) }; self = i }
    public var generatedContent: GeneratedContent { .init(kind: .number(Double(self))) }
    public static var generationSchema: GenerationSchema { .init(type: Self.self, properties: []) }
}
extension Double: Generable {
    public init(_ content: GeneratedContent) throws { guard case let .number(v) = content.kind else { throw wrong(Self.self, content) }; self = v }
    public var generatedContent: GeneratedContent { .init(kind: .number(self)) }
    public static var generationSchema: GenerationSchema { .init(type: Self.self, properties: []) }
}
extension Float: Generable {
    public init(_ content: GeneratedContent) throws { self = Float(try Double(content)) }
    public var generatedContent: GeneratedContent { .init(kind: .number(Double(self))) }
    public static var generationSchema: GenerationSchema { .init(type: Self.self, properties: []) }
}
extension Decimal: Generable {
    public init(_ content: GeneratedContent) throws { self = Decimal(try Double(content)) }
    public var generatedContent: GeneratedContent { .init(kind: .number(NSDecimalNumber(decimal: self).doubleValue)) }
    public static var generationSchema: GenerationSchema { .init(type: Self.self, properties: []) }
}
extension Array: ConvertibleFromGeneratedContent where Element: ConvertibleFromGeneratedContent {
    public init(_ content: GeneratedContent) throws { guard case let .array(v) = content.kind else { throw wrong(Self.self, content) }; self = try v.map { try Element($0) } }
}
extension Array: InstructionsRepresentable where Element: ConvertibleToGeneratedContent {}
extension Array: PromptRepresentable where Element: ConvertibleToGeneratedContent {}
extension Array: ConvertibleToGeneratedContent where Element: ConvertibleToGeneratedContent {
    public var generatedContent: GeneratedContent { .init(kind: .array(map(\.generatedContent))) }
}
extension Array: Generable where Element: Generable {
    public typealias PartiallyGenerated = [Element.PartiallyGenerated]
    public static var generationSchema: GenerationSchema { .init(type: Self.self, properties: []) }
}
extension Optional: InstructionsRepresentable where Wrapped: ConvertibleToGeneratedContent {}
extension Optional: PromptRepresentable where Wrapped: ConvertibleToGeneratedContent {}
extension Optional: ConvertibleToGeneratedContent where Wrapped: ConvertibleToGeneratedContent {
    public var generatedContent: GeneratedContent { map(\.generatedContent) ?? .init(kind: .null) }
}
public extension Optional where Wrapped: Generable { typealias PartiallyGenerated = Wrapped.PartiallyGenerated }

// MARK: - Guides and schemas

public struct GenerationGuide<Value> {
    init() {}
}
extension GenerationGuide where Value == String {
    public static func constant(_ value: String) -> Self { .init() }
    public static func anyOf(_ values: [String]) -> Self { .init() }
    public static func pattern<Output>(_ regex: Regex<Output>) -> Self { .init() }
}
extension GenerationGuide where Value: Comparable {
    public static func minimum(_ value: Value) -> Self { .init() }
    public static func maximum(_ value: Value) -> Self { .init() }
    public static func range(_ range: ClosedRange<Value>) -> Self { .init() }
}
extension GenerationGuide {
    public static func minimumCount<Element>(_ count: Int) -> Self where Value == [Element] { .init() }
    public static func maximumCount<Element>(_ count: Int) -> Self where Value == [Element] { .init() }
    public static func count<Element>(_ range: ClosedRange<Int>) -> Self where Value == [Element] { .init() }
    public static func count<Element>(_ count: Int) -> Self where Value == [Element] { .init() }
    public static func element<Element>(_ guide: GenerationGuide<Element>) -> Self where Value == [Element] { .init() }
}

public struct GenerationSchema: Sendable, Codable, CustomDebugStringConvertible {
    public struct Property: Sendable {
        var name: String, description: String?
        public init<Value: Generable>(name: String, description: String? = nil, type: Value.Type, guides: [GenerationGuide<Value>] = []) { self.name = name; self.description = description }
        public init<Value: Generable>(name: String, description: String? = nil, type: Value?.Type, guides: [GenerationGuide<Value>] = []) { self.name = name; self.description = description }
    }
    public enum SchemaError: Error, LocalizedError { case duplicateType(schema: String?, type: String), duplicateProperty(schema: String, property: String), emptyTypeChoices(schema: String), undefinedReferences(schema: String?, references: [String]) }

    var name: String, description: String?, properties: [String]
    public init(type: any Generable.Type, description: String? = nil, properties: [Property]) { name = "\(type)"; self.description = description; self.properties = properties.map(\.name) }
    public init(type: any Generable.Type, description: String? = nil, anyOf choices: [String]) { name = "\(type)"; self.description = description; properties = choices }
    public init(type: any Generable.Type, description: String? = nil, anyOf types: [any Generable.Type]) { name = "\(type)"; self.description = description; properties = types.map { "\($0)" } }
    public init(root: DynamicGenerationSchema, dependencies: [DynamicGenerationSchema]) throws { name = root.name; description = nil; properties = [] }
    public var debugDescription: String { "\(name)(\(properties.joined(separator: ", ")))" }
}

public struct DynamicGenerationSchema: Sendable {
    public struct Property: Sendable { public init(name: String, description: String? = nil, schema: DynamicGenerationSchema, isOptional: Bool = false) {} }
    var name: String
    public init(name: String, description: String? = nil, properties: [Property]) { self.name = name }
    public init(name: String, description: String? = nil, anyOf choices: [DynamicGenerationSchema]) { self.name = name }
    public init(name: String, description: String? = nil, anyOf choices: [String]) { self.name = name }
    public init(arrayOf schema: DynamicGenerationSchema, minimumElements: Int? = nil, maximumElements: Int? = nil) { name = schema.name }
    public init<Value: Generable>(type: Value.Type, guides: [GenerationGuide<Value>] = []) { name = "\(type)" }
    public init(referenceTo name: String) { self.name = name }
}

@attached(extension, conformances: Generable, names: named(init(_:)), named(generatedContent), named(PartiallyGenerated), named(generationSchema))
@attached(member, names: named(init(_:)), named(generatedContent), named(PartiallyGenerated), named(generationSchema))
public macro Generable(description: String? = nil) = #externalMacro(module: "FoundationModelsMacros", type: "GenerableMacro")

@attached(peer) public macro Guide<T>(description: String? = nil, _ guides: GenerationGuide<T>...) = #externalMacro(module: "FoundationModelsMacros", type: "GuideMacro")
@attached(peer) public macro Guide<Output>(description: String? = nil, _ guides: Regex<Output>) = #externalMacro(module: "FoundationModelsMacros", type: "GuideMacro")
@attached(peer) public macro Guide(description: String) = #externalMacro(module: "FoundationModelsMacros", type: "GuideMacro")

// MARK: - Instructions, prompts and tools

public protocol InstructionsRepresentable { var instructionsRepresentation: Instructions { get } }
public protocol PromptRepresentable { var promptRepresentation: Prompt { get } }

public struct Instructions: Sendable, InstructionsRepresentable {
    var text: String
    init(text: String) { self.text = text }
    public init(_ content: some InstructionsRepresentable) { self = content.instructionsRepresentation }
    public init(@InstructionsBuilder _ content: () throws -> Instructions) rethrows { self = try content() }
    public var instructionsRepresentation: Instructions { self }
}
public struct Prompt: Sendable, PromptRepresentable {
    var text: String
    init(text: String) { self.text = text }
    public init(_ content: some PromptRepresentable) { self = content.promptRepresentation }
    public init(@PromptBuilder _ content: () throws -> Prompt) rethrows { self = try content() }
    public var promptRepresentation: Prompt { self }
}

@resultBuilder public struct InstructionsBuilder {
    public static func buildExpression(_ e: some InstructionsRepresentable) -> Instructions { e.instructionsRepresentation }
    public static func buildBlock(_ parts: Instructions...) -> Instructions { .init(text: parts.map(\.text).joined(separator: "\n")) }
    public static func buildArray(_ parts: [Instructions]) -> Instructions { .init(text: parts.map(\.text).joined(separator: "\n")) }
    public static func buildOptional(_ part: Instructions?) -> Instructions { part ?? .init(text: "") }
    public static func buildEither(first: Instructions) -> Instructions { first }
    public static func buildEither(second: Instructions) -> Instructions { second }
    public static func buildLimitedAvailability(_ part: Instructions) -> Instructions { part }
}
@resultBuilder public struct PromptBuilder {
    public static func buildExpression(_ e: some PromptRepresentable) -> Prompt { e.promptRepresentation }
    public static func buildBlock(_ parts: Prompt...) -> Prompt { .init(text: parts.map(\.text).joined(separator: "\n")) }
    public static func buildArray(_ parts: [Prompt]) -> Prompt { .init(text: parts.map(\.text).joined(separator: "\n")) }
    public static func buildOptional(_ part: Prompt?) -> Prompt { part ?? .init(text: "") }
    public static func buildEither(first: Prompt) -> Prompt { first }
    public static func buildEither(second: Prompt) -> Prompt { second }
    public static func buildLimitedAvailability(_ part: Prompt) -> Prompt { part }
}

public protocol Tool<Arguments, Output>: Sendable {
    associatedtype Output: PromptRepresentable
    associatedtype Arguments: ConvertibleFromGeneratedContent
    var name: String { get }
    var description: String { get }
    var parameters: GenerationSchema { get }
    var includesSchemaInInstructions: Bool { get }
    @concurrent func call(arguments: Arguments) async throws -> Output
}
public extension Tool {
    var name: String { "\(Self.self)" }
    var includesSchemaInInstructions: Bool { true }
}
public extension Tool where Arguments: Generable { var parameters: GenerationSchema { Arguments.generationSchema } }

public struct ToolOutput: Sendable, PromptRepresentable {
    public var promptRepresentation: Prompt
    public init(_ text: String) { promptRepresentation = Prompt(text: text) }
    public init(_ content: GeneratedContent) { promptRepresentation = Prompt(text: content.jsonString) }
}

// MARK: - A session

public struct GenerationOptions: Equatable, Sendable {
    public struct SamplingMode: Equatable, Sendable {
        var name: String
        public static var greedy: SamplingMode { .init(name: "greedy") }
        public static func random(top k: Int, seed: UInt64? = nil) -> SamplingMode { .init(name: "top \(k)") }
        public static func random(probabilityThreshold: Double, seed: UInt64? = nil) -> SamplingMode { .init(name: "probability \(probabilityThreshold)") }
    }
    public var sampling: SamplingMode?
    public var temperature: Double?
    public var maximumResponseTokens: Int?
    public var samplingMode: SamplingMode? { get { sampling } set { sampling = newValue } }
    public init(sampling: SamplingMode? = nil, temperature: Double? = nil, maximumResponseTokens: Int? = nil) { self.sampling = sampling; self.temperature = temperature; self.maximumResponseTokens = maximumResponseTokens }
    public init(samplingMode: SamplingMode?, temperature: Double? = nil, maximumResponseTokens: Int? = nil) { self.init(sampling: samplingMode, temperature: temperature, maximumResponseTokens: maximumResponseTokens) }
}

public struct Transcript: Equatable, Sendable, RandomAccessCollection {
    public struct TextSegment: Equatable, Sendable, Identifiable { public var id: String, content: String; public init(id: String = UUID().uuidString, content: String) { self.id = id; self.content = content } }
    public struct StructuredSegment: Equatable, Sendable, Identifiable { public var id: String, source: String, content: GeneratedContent; public init(id: String = UUID().uuidString, source: String, content: GeneratedContent) { self.id = id; self.source = source; self.content = content } }
    public enum Segment: Equatable, Sendable, Identifiable {
        case text(TextSegment), structure(StructuredSegment)
        public var id: String { switch self { case let .text(s): s.id; case let .structure(s): s.id } }
    }
    public struct Instructions: Equatable, Sendable, Identifiable { public var id: String, segments: [Segment]; public init(id: String = UUID().uuidString, segments: [Segment], toolDefinitions: [ToolDefinition] = []) { self.id = id; self.segments = segments } }
    public struct ToolDefinition: Equatable, Sendable { public var name: String, description: String; public init(name: String, description: String, parameters: GenerationSchema) { self.name = name; self.description = description } }
    public struct Prompt: Equatable, Sendable, Identifiable { public var id: String, segments: [Segment], options: GenerationOptions; public init(id: String = UUID().uuidString, segments: [Segment], options: GenerationOptions = .init()) { self.id = id; self.segments = segments; self.options = options } }
    public struct Response: Equatable, Sendable, Identifiable { public var id: String, assetIDs: [String], segments: [Segment]; public init(id: String = UUID().uuidString, assetIDs: [String], segments: [Segment]) { self.id = id; self.assetIDs = assetIDs; self.segments = segments } }
    public struct ToolCall: Equatable, Sendable, Identifiable { public var id: String, toolName: String, arguments: GeneratedContent }
    public struct ToolCalls: Equatable, Sendable, Identifiable { public var id: String, calls: [ToolCall] }
    public struct ToolOutput: Equatable, Sendable, Identifiable { public var id: String, toolName: String, segments: [Segment] }
    public enum Entry: Equatable, Sendable, Identifiable {
        case instructions(Instructions), prompt(Prompt), toolCalls(ToolCalls), toolOutput(ToolOutput), response(Response)
        public var id: String { switch self { case let .instructions(e): e.id; case let .prompt(e): e.id; case let .toolCalls(e): e.id; case let .toolOutput(e): e.id; case let .response(e): e.id } }
    }
    var entries: [Entry]
    public init(entries: some Sequence<Entry> = []) { self.entries = Array(entries) }
    public var startIndex: Int { 0 }
    public var endIndex: Int { entries.count }
    public subscript(index: Int) -> Entry { entries[index] }
}

@Observable public final class LanguageModelSession: @unchecked Sendable {
    public private(set) var isResponding = false
    public private(set) var transcript: Transcript

    public convenience init(model: SystemLanguageModel = .default, tools: [any Tool] = [], @InstructionsBuilder instructions: () throws -> Instructions) rethrows { self.init(model: model, tools: tools, instructions: try instructions()) }
    public convenience init(model: SystemLanguageModel = .default, tools: [any Tool] = [], instructions: String) { self.init(model: model, tools: tools, instructions: Instructions(text: instructions)) }
    public init(model: SystemLanguageModel = .default, tools: [any Tool] = [], instructions: Instructions? = nil) {
        transcript = Transcript(entries: instructions.map { [.instructions(.init(segments: [.text(.init(content: $0.text))]))] } ?? [])
    }
    public init(model: SystemLanguageModel = .default, tools: [any Tool] = [], transcript: Transcript) { self.transcript = transcript }

    public func prewarm(promptPrefix: Prompt? = nil) {}

    public struct Response<Content> { public let content: Content; public let rawContent: GeneratedContent; public let transcriptEntries: ArraySlice<Transcript.Entry> }

    public struct ResponseStream<Content: Generable>: AsyncSequence {
        public struct Snapshot { public var content: Content.PartiallyGenerated; public var rawContent: GeneratedContent }
        public typealias Element = Snapshot
        public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async throws -> Snapshot? { throw GenerationError.assetsUnavailable(.none) } }
        public func makeAsyncIterator() -> AsyncIterator { .init() }
        public func collect() async throws -> Response<Content> { throw GenerationError.assetsUnavailable(.none) }
    }

    @discardableResult public func respond(to prompt: String, options: GenerationOptions = .init()) async throws -> Response<String> { throw GenerationError.assetsUnavailable(.none) }
    @discardableResult public func respond(to prompt: Prompt, options: GenerationOptions = .init()) async throws -> Response<String> { throw GenerationError.assetsUnavailable(.none) }
    @discardableResult public func respond(options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<String> { throw GenerationError.assetsUnavailable(.none) }
    @discardableResult public func respond<Content: Generable>(to prompt: String, generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) async throws -> Response<Content> { throw GenerationError.assetsUnavailable(.none) }
    @discardableResult public func respond<Content: Generable>(to prompt: Prompt, generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) async throws -> Response<Content> { throw GenerationError.assetsUnavailable(.none) }
    @discardableResult public func respond<Content: Generable>(generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<Content> { throw GenerationError.assetsUnavailable(.none) }
    @discardableResult public func respond(to prompt: String, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) async throws -> Response<GeneratedContent> { throw GenerationError.assetsUnavailable(.none) }
    @discardableResult public func respond(to prompt: Prompt, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) async throws -> Response<GeneratedContent> { throw GenerationError.assetsUnavailable(.none) }

    public func streamResponse(to prompt: String, options: GenerationOptions = .init()) -> ResponseStream<String> { .init() }
    public func streamResponse(to prompt: Prompt, options: GenerationOptions = .init()) -> ResponseStream<String> { .init() }
    public func streamResponse(options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) rethrows -> ResponseStream<String> { .init() }
    public func streamResponse<Content: Generable>(to prompt: String, generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) -> ResponseStream<Content> { .init() }
    public func streamResponse<Content: Generable>(to prompt: Prompt, generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) -> ResponseStream<Content> { .init() }
    public func streamResponse<Content: Generable>(generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) rethrows -> ResponseStream<Content> { .init() }

    public enum GenerationError: Error, LocalizedError {
        public struct Context: Sendable {
            public let debugDescription: String
            public init(debugDescription: String) { self.debugDescription = debugDescription }
            static let none = Context(debugDescription: "There is no language model on this device.")
        }
        public struct Refusal: Sendable {
            public init(transcriptEntries: [Transcript.Entry]) {}
            public var explanation: Response<String> { get async throws { throw GenerationError.assetsUnavailable(.none) } }
        }
        case exceededContextWindowSize(Context), assetsUnavailable(Context), guardrailViolation(Context), unsupportedGuide(Context), unsupportedLanguageOrLocale(Context), decodingFailure(Context), rateLimited(Context), concurrentRequests(Context), refusal(Refusal, Context)
        public var errorDescription: String? {
            switch self {
            case let .exceededContextWindowSize(c), let .assetsUnavailable(c), let .guardrailViolation(c), let .unsupportedGuide(c), let .unsupportedLanguageOrLocale(c), let .decodingFailure(c), let .rateLimited(c), let .concurrentRequests(c), let .refusal(_, c): c.debugDescription
            }
        }
    }

    public struct ToolCallError: Error, LocalizedError {
        public var tool: any Tool
        public var underlyingError: any Error
        public init(tool: any Tool, underlyingError: any Error) { self.tool = tool; self.underlyingError = underlyingError }
        public var errorDescription: String? { underlyingError.localizedDescription }
    }
}

public struct LanguageModelFeedback: Sendable {
    public enum Sentiment: Sendable, CaseIterable { case positive, negative, neutral }
}
