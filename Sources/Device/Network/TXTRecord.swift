public import Foundation
import AppleStubs

/// A Bonjour service's list of names and values, as DNS writes it: `name=value`, each after its length.
public struct NWTXTRecord: Sendable, Equatable, Collection, CustomDebugStringConvertible {
    public enum Entry: Hashable, CustomDebugStringConvertible, Sendable {
        case none, empty, string(String), data(Data)
        public init(_ data: Data?) {
            guard let data else { self = .none; return }
            self = data.isEmpty ? .empty : String(data: data, encoding: .utf8).map(Entry.string) ?? .data(data)
        }
        public var data: Data? { switch self { case .none: nil; case .empty: Data(); case .string(let s): Data(s.utf8); case .data(let d): d } }
        public var debugDescription: String { switch self { case .none: "none"; case .empty: "empty"; case .string(let s): s; case .data(let d): d.debugDescription } }
    }
    public typealias Element = (key: String, value: Entry)
    public struct Index: Comparable, Sendable { let at: Int; public static func < (a: Index, b: Index) -> Bool { a.at < b.at } }

    private struct Pair: Hashable, Sendable { var key: String, value: Entry }
    private var pairs: [Pair] = []

    public init(_ dictionary: [String: String] = [:]) { pairs = dictionary.sorted { $0.key < $1.key }.map { Pair(key: $0.key, value: $0.value.isEmpty ? .empty : .string($0.value)) } }
    public init(_ data: Data) {
        var rest = [UInt8](data)[...]
        while let length = rest.popFirst() {
            let item = rest.prefix(Int(length)); rest = rest.dropFirst(Int(length))
            let sign = item.firstIndex(of: UInt8(ascii: "=")), key = String(decoding: item[..<(sign ?? item.endIndex)], as: UTF8.self)
            if !key.isEmpty { setEntry(Entry(sign.map { Data(item[($0 + 1)...]) }), for: key) }
        }
    }
    public var data: Data {
        pairs.reduce(into: Data()) { out, pair in
            let item = Array(pair.key.utf8) + (pair.value.data.map { [UInt8(ascii: "=")] + $0 } ?? [])
            if item.count < 256 { out.append(UInt8(item.count)); out.append(contentsOf: item) }
        }
    }
    // A name is the same in capitals and small letters.
    private func index(of key: String) -> Int? { pairs.firstIndex { $0.key.caseInsensitiveCompare(key) == .orderedSame } }
    public func getEntry(for key: String) -> Entry? { index(of: key).map { pairs[$0].value } }
    @discardableResult public mutating func setEntry(_ entry: Entry, for key: String) -> Bool {
        if let at = index(of: key) { pairs[at].value = entry } else { pairs.append(Pair(key: key, value: entry)) }
        return true
    }
    @discardableResult public mutating func removeEntry(key: String) -> Bool { guard let at = index(of: key) else { return false }; pairs.remove(at: at); return true }
    public subscript(key: String) -> String? {
        get { switch getEntry(for: key) { case .string(let s): s; case .empty: ""; default: nil } }
        set { if let newValue { setEntry(newValue.isEmpty ? .empty : .string(newValue), for: key) } else { removeEntry(key: key) } }
    }
    public var dictionary: [String: String] { pairs.reduce(into: [:]) { out, pair in out[pair.key] = self[pair.key] ?? "" } }

    public var startIndex: Index { Index(at: 0) }
    public var endIndex: Index { Index(at: pairs.count) }
    public func index(after i: Index) -> Index { Index(at: i.at + 1) }
    public subscript(position: Index) -> Element { (pairs[position.at].key, pairs[position.at].value) }
    public var debugDescription: String { pairs.map { "\($0.key)=\($0.value.debugDescription)" }.joined(separator: " ") }
}
extension NWTXTRecord: StubDefault { public static var stubDefault: NWTXTRecord { NWTXTRecord() } }
