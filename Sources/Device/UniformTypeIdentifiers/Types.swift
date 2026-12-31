// UniformTypeIdentifiers, written by hand: what kind of file a name, a MIME type or an identifier says.
// The system's own types are in Declared.swift; an app's are those it names (exportedAs, importedAs).
import AppleAdditions
import AppleStubs
@_exported import Foundation

public struct UTTagClass: RawRepresentable, Hashable, Codable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let filenameExtension = UTTagClass(rawValue: "public.filename-extension")
    public static let mimeType = UTTagClass(rawValue: "public.mime-type")
    public var description: String { rawValue }
    public var debugDescription: String { rawValue }
}

public struct UTType: Sendable {
    public let identifier: String
    /// What an app's own type, or one made for an unknown tag, conforms to.
    private var parents: [String] = []
    private var tag: [UTTagClass: [String]] = [:]

    init(known identifier: String) { self.identifier = identifier }
    private init(_ identifier: String, parents: [String], tag: [UTTagClass: [String]] = [:]) { self.identifier = identifier; self.parents = parents; self.tag = tag }

    /// Nil for an identifier no one declares.
    public init?(_ identifier: String) {
        let identifier = identifier.lowercased()
        guard Self.declared[identifier] != nil else { return nil }
        self.init(known: identifier)
    }
    public init(exportedAs identifier: String, conformingTo parentType: UTType? = nil) { self = Self.app(identifier, parentType) }
    public init(importedAs identifier: String, conformingTo parentType: UTType? = nil) { self = Self.app(identifier, parentType) }
    private static func app(_ identifier: String, _ parent: UTType?) -> UTType {
        declared[identifier] == nil ? UTType(identifier, parents: [parent?.identifier ?? "public.data"]) : UTType(known: identifier)
    }

    public init?(filenameExtension: String, conformingTo supertype: UTType = .data) { self.init(tag: filenameExtension, tagClass: .filenameExtension, conformingTo: supertype) }
    public init?(mimeType: String, conformingTo supertype: UTType = .data) { self.init(tag: mimeType, tagClass: .mimeType, conformingTo: supertype) }
    /// A tag no type declares has a type of its own, a dynamic one.
    public init?(tag: String, tagClass: UTTagClass, conformingTo supertype: UTType?) {
        guard !tag.isEmpty, let type = Self.types(tag: tag, tagClass: tagClass, conformingTo: supertype).first else { return nil }
        self = type
    }
    public static func types(tag: String, tagClass: UTTagClass, conformingTo supertype: UTType?) -> [UTType] {
        let tag = tag.lowercased()
        // A name's type is the one that prefers it, then any other that takes it ("mp4" is a movie before it is a sound).
        let found = declarations.filter { tagClass == .mimeType ? $0.mime == tag : $0.extensions.contains(tag) }
            .map { UTType(known: $0.identifier) }.filter { type in supertype.map { type.conforms(to: $0) } ?? true }
        guard found.isEmpty else { return found }
        let code = tag.utf8.map { String($0, radix: 36) }.joined()
        return [UTType("dyn.a\(tagClass == .mimeType ? "m" : "h")\(code)", parents: [supertype?.identifier ?? "public.data"], tag: [tagClass: [tag]])]
    }

    public var tags: [UTTagClass: [String]] {
        guard let declaration = Self.declared[identifier] else { return tag }
        var tags: [UTTagClass: [String]] = declaration.extensions.isEmpty ? [:] : [.filenameExtension: declaration.extensions]
        if let mime = declaration.mime { tags[.mimeType] = [mime] }
        return tags
    }
    public var preferredFilenameExtension: String? { tags[.filenameExtension]?.first }
    public var preferredMIMEType: String? { tags[.mimeType]?.first }
    public var localizedDescription: String? { nil }
    public var version: Int? { nil }
    public var referenceURL: URL? { nil }
    public var isDynamic: Bool { identifier.hasPrefix("dyn.") }
    public var isDeclared: Bool { !isDynamic }
    public var isPublic: Bool { identifier.hasPrefix("public.") }

    /// Every type above this one.
    public var supertypes: Set<UTType> {
        var found: Set<String> = [], waiting = Self.declared[identifier]?.parents ?? parents
        while let next = waiting.popLast() { if found.insert(next).inserted { waiting += Self.declared[next]?.parents ?? [] } }
        return Set(found.map { UTType(known: $0) })
    }
    public func conforms(to type: UTType) -> Bool { self == type || isSubtype(of: type) }
    public func isSubtype(of type: UTType) -> Bool { supertypes.contains(type) }
    public func isSupertype(of type: UTType) -> Bool { type.isSubtype(of: self) }
}

extension UTType: Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible {
    public static func == (a: UTType, b: UTType) -> Bool { a.identifier == b.identifier }
    public func hash(into hasher: inout Hasher) { hasher.combine(identifier) }
    public var description: String { identifier }
    public var debugDescription: String { identifier }
    public init(from decoder: any Decoder) throws {
        let identifier = try decoder.singleValueContainer().decode(String.self)
        self = UTType(identifier) ?? UTType(exportedAs: identifier)
    }
    public func encode(to encoder: any Encoder) throws { var container = encoder.singleValueContainer(); try container.encode(identifier) }
}

extension UTType: StubDefault { public static var stubDefault: UTType { .data } }

// MARK: - Names

extension UTType {
    /// The name with this type's extension, unless it has one of them already.
    func named(_ name: String) -> String {
        let extensions = tags[.filenameExtension] ?? []
        guard let preferred = extensions.first, !extensions.contains((name as NSString).pathExtension.lowercased()) else { return name }
        return "\(name).\(preferred)"
    }
}
extension URL {
    public func appendingPathComponent(_ partialName: String, conformingTo contentType: UTType) -> URL {
        appendingPathComponent(contentType.named(partialName), isDirectory: contentType.conforms(to: .directory))
    }
    public mutating func appendPathComponent(_ partialName: String, conformingTo contentType: UTType) { self = appendingPathComponent(partialName, conformingTo: contentType) }
    public func appendingPathExtension(for contentType: UTType) -> URL { deletingLastPathComponent().appendingPathComponent(contentType.named(lastPathComponent)) }
    public mutating func appendPathExtension(for contentType: UTType) { self = appendingPathExtension(for: contentType) }
}
extension NSString {
    public func appendingPathComponent(_ partialName: String, conformingTo contentType: UTType) -> String { appendingPathComponent(contentType.named(partialName)) }
    public func appendingPathExtension(for contentType: UTType) -> String { contentType.named(self as String) }
}
extension URLResourceValues {
    /// Not read from the file: Linux keeps no type beside it.
    public var contentType: UTType? { nil }
}

// MARK: - Things handed over

extension NSItemProvider {
    public var registeredContentTypes: [UTType] { registeredTypeIdentifiers.map { UTType($0) ?? UTType(exportedAs: $0) } }
    public var registeredContentTypesForOpenInPlace: [UTType] { [] }
    public func registeredContentTypes(conformingTo contentType: UTType) -> [UTType] { registeredContentTypes.filter { $0.conforms(to: contentType) } }
}

// MARK: - Objective-C's face

public class UTTypeReference: NSObject, @unchecked Sendable {
    let type: UTType
    init(_ type: UTType) { self.type = type }
    public convenience init?(_ identifier: String) { guard let type = UTType(identifier) else { return nil }; self.init(type) }
    public convenience init?(filenameExtension: String) { guard let type = UTType(filenameExtension: filenameExtension) else { return nil }; self.init(type) }
    public convenience init?(mimeType: String) { guard let type = UTType(mimeType: mimeType) else { return nil }; self.init(type) }
    public convenience init(exportedAs identifier: String) { self.init(UTType(exportedAs: identifier)) }
    public convenience init(importedAs identifier: String) { self.init(UTType(importedAs: identifier)) }
    public var identifier: String { type.identifier }
    public var preferredFilenameExtension: String? { type.preferredFilenameExtension }
    public var preferredMIMEType: String? { type.preferredMIMEType }
    public func conforms(to other: UTType) -> Bool { type.conforms(to: other) }
    public override func isEqual(_ object: Any?) -> Bool { (object as? UTTypeReference)?.type == type }
    public override var hash: Int { type.hashValue }
}
