// Realm (Apache 2.0) keeps its database in C++, which Linux's apps are not given: its Swift names as its public
// documentation gives them, over objects kept in memory. What an app writes it reads back, sorted, filtered and observed;
// nothing is written to a file, so each launch starts with an empty database.
import Combine
import CoreData
import Foundation
import SwiftUI

// MARK: - Values

/// What a property of an object can hold.
public protocol _RealmSchemaDiscoverable { static func _realmDefault() -> Self }
public typealias _Persistable = _RealmSchemaDiscoverable
public protocol RealmCollectionValue: Hashable {}
public protocol PersistableEnum: _RealmSchemaDiscoverable, RealmCollectionValue, RawRepresentable, CaseIterable {}
public protocol RealmEnum: RealmCollectionValue, RawRepresentable {}
extension PersistableEnum { public static func _realmDefault() -> Self { allCases.first! } }
extension Int: _Persistable, RealmCollectionValue { public static func _realmDefault() -> Int { 0 } }
extension Int8: _Persistable, RealmCollectionValue { public static func _realmDefault() -> Int8 { 0 } }
extension Int16: _Persistable, RealmCollectionValue { public static func _realmDefault() -> Int16 { 0 } }
extension Int32: _Persistable, RealmCollectionValue { public static func _realmDefault() -> Int32 { 0 } }
extension Int64: _Persistable, RealmCollectionValue { public static func _realmDefault() -> Int64 { 0 } }
extension Bool: _Persistable, RealmCollectionValue { public static func _realmDefault() -> Bool { false } }
extension Double: _Persistable, RealmCollectionValue { public static func _realmDefault() -> Double { 0 } }
extension Float: _Persistable, RealmCollectionValue { public static func _realmDefault() -> Float { 0 } }
extension String: _Persistable, RealmCollectionValue { public static func _realmDefault() -> String { "" } }
extension Date: _Persistable, RealmCollectionValue { public static func _realmDefault() -> Date { Date(timeIntervalSince1970: 0) } }
extension Data: _Persistable, RealmCollectionValue { public static func _realmDefault() -> Data { Data() } }
extension UUID: _Persistable, RealmCollectionValue { public static func _realmDefault() -> UUID { UUID() } }
extension Decimal: _Persistable, RealmCollectionValue { public static func _realmDefault() -> Decimal { 0 } }
extension Optional: _RealmSchemaDiscoverable { public static func _realmDefault() -> Wrapped? { nil } }
extension Optional: RealmCollectionValue where Wrapped: RealmCollectionValue {}

public final class ObjectId: NSObject, _Persistable, RealmCollectionValue, Codable, @unchecked Sendable {
    public let stringValue: String
    public override convenience init() { self.init(bytes: (0..<12).map { _ in UInt8.random(in: 0...255) }) }
    private init(bytes: [UInt8]) { stringValue = bytes.map { String(format: "%02x", $0) }.joined() }
    public init(string: String) throws {
        guard string.count == 24, string.allSatisfy(\.isHexDigit) else { throw Realm.Error(.fail) }
        stringValue = string.lowercased()
    }
    public static func generate() -> ObjectId { ObjectId() }
    public static func _realmDefault() -> Self { unsafeDowncast(ObjectId(), to: Self.self) }
    public override var description: String { stringValue }
    public override var hash: Int { stringValue.hashValue }
    public override func isEqual(_ object: Any?) -> Bool { (object as? ObjectId)?.stringValue == stringValue }
    public init(from decoder: any Decoder) throws { stringValue = try decoder.singleValueContainer().decode(String.self) }
    public func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(stringValue) }
}

// MARK: - Objects

private protocol Stored: AnyObject { var isPrimaryKey: Bool { get }; var origin: String? { get }; var any: Any { get set } }
private func unwrapped(_ value: Any) -> Any? {
    let mirror = Mirror(reflecting: value); guard mirror.displayStyle == .optional else { return value }
    return mirror.children.first.flatMap { unwrapped($0.value) }
}

open class ObjectBase: NSObject, ObservableObject, MotuKeyedValues {
    public let objectWillChange = ObservableObjectPublisher()
    fileprivate var home: Store?, gone = false, links: [String: [ObjectBase]] = [:]
    public required override init() { super.init() }

    /// Its properties and what they hold, a wrapped one by its own name.
    fileprivate var properties: [(name: String, value: Any, box: (any Stored)?)] {
        var out: [(String, Any, (any Stored)?)] = [], mirror: Mirror? = Mirror(reflecting: self)
        while let m = mirror, m.subjectType != ObjectBase.self {
            for c in m.children {
                guard let label = c.label else { continue }
                if let box = c.value as? any PersistedBox { out.append((String(label.dropFirst()), box.stored.any, box.stored)) } else { out.append((label, c.value, nil)) }
            }
            mirror = m.superclassMirror
        }
        return out
    }
    open func value(forKey key: String) -> Any? { properties.first { $0.name == key }.flatMap { unwrapped($0.value) } }
    open func setValue(_ value: Any?, forKey key: String) { if let box = properties.first(where: { $0.name == key })?.box { objectWillChange.send(); box.any = value as Any } }
    public subscript(key: String) -> Any? { get { value(forKey: key) } set { setValue(newValue, forKey: key) } }

    /// What its class declares, by name.
    public var objectSchema: ObjectSchema {
        let key = type(of: self).primaryKey()
        return ObjectSchema(className: type(of: self).className(), properties: properties.map { Property(name: $0.name, isPrimaryKey: $0.box?.isPrimaryKey == true || $0.name == key, isOptional: Mirror(reflecting: $0.value).displayStyle == .optional) })
    }

    open class func primaryKey() -> String? { nil }
    open class func ignoredProperties() -> [String] { [] }
    open class func indexedProperties() -> [String] { [] }
    open class func className() -> String { "\(self)" }

    fileprivate var key: AnyHashable? {
        let p = properties; let name = type(of: self).primaryKey()
        guard let held = p.first(where: { q in name == nil ? q.box?.isPrimaryKey == true : q.name == name }) else { return nil }
        return unwrapped(held.value) as? AnyHashable
    }
    /// The objects it holds, which are stored with it.
    fileprivate var held: [ObjectBase] { properties.flatMap { p -> [ObjectBase] in
        guard p.box?.origin == nil, let v = unwrapped(p.value) else { return [] }
        return (v as? ObjectBase).map { [$0] } ?? (v as? any ObjectHolder)?.heldObjects ?? []
    } }
    fileprivate var fingerprint: String { properties.map { p in
        guard let v = unwrapped(p.value) else { return "-" }
        return (v as? ObjectBase).map { "\(ObjectIdentifier($0))" } ?? (v as? any ObjectHolder)?.heldPrint ?? "\(v)"
    }.joined(separator: "|") }

    public var isInvalidated: Bool { gone }
    public var isFrozen: Bool { false }
    public var realm: Realm? { home.map { Realm($0) } }
    public func freeze() -> Self { self }
    public func thaw() -> Self? { gone ? nil : self }
    public func isSameObject(as other: ObjectBase?) -> Bool { self === other || (other != nil && type(of: self) == type(of: other!) && key != nil && key == other?.key) }
    open override var description: String { "\(type(of: self)) {\n" + properties.map { "\t\($0.name) = \(unwrapped($0.value).map { "\($0)" } ?? "(null)");\n" }.joined() + "}" }
    fileprivate func take(_ value: Any) {
        for p in properties { guard let box = p.box else { continue }
            if let d = value as? [String: Any] { if let v = d[p.name] { box.any = v } } else if let o = value as? ObjectBase, let v = o.properties.first(where: { $0.name == p.name }) { box.any = v.value }
        }
    }
}
public typealias RealmSwiftObject = Object
open class Object: ObjectBase, RealmCollectionValue, ThreadConfined {
    public required init() { super.init() }
    public convenience init(value: Any) { self.init(); take(value) }
    public func observe<T: Object>(keyPaths: [String]? = nil, on queue: DispatchQueue? = nil, _ block: @escaping (ObjectChange<T>) -> Void) -> NotificationToken {
        var last = fingerprint
        return Store.watching(home) { [weak self] in
            guard let self, let me = self as? T else { return }
            if self.gone { block(.deleted) } else if self.fingerprint != last { last = self.fingerprint; block(.change(me, [])) }
        }
    }
}
open class EmbeddedObject: ObjectBase, RealmCollectionValue, ThreadConfined {
    public required init() { super.init() }
    public convenience init(value: Any) { self.init(); take(value) }
}
public typealias DynamicObject = Object
public protocol ThreadConfined { var realm: Realm? { get }; var isInvalidated: Bool { get } }
public protocol ObjectKeyIdentifiable: Identifiable, ObjectBase { var id: UInt64 { get } }
extension ObjectKeyIdentifiable { public var id: UInt64 { UInt64(UInt(bitPattern: key?.hashValue ?? ObjectIdentifier(self).hashValue)) } }
public struct PropertyChange { public let name: String, oldValue: Any?, newValue: Any? }
public enum ObjectChange<T> { case error(NSError), change(T, [PropertyChange]), deleted }

private protocol PersistedBox { var stored: any Stored { get } }
@propertyWrapper public struct Persisted<Value: _Persistable>: PersistedBox {
    private final class Box: Stored {
        var value: Value?, isPrimaryKey: Bool, origin: String?
        init(_ v: Value?, _ key: Bool, _ origin: String? = nil) { value = v; isPrimaryKey = key; self.origin = origin }
        var now: Value { if let value { return value }; let v = Value._realmDefault(); value = v; return v }
        var any: Any { get { now } set { if let v = newValue as? Value { value = v } else if let v = newValue as? [Any], let list = now as? any ObjectHolder { list.fill(v) } } }
    }
    private let box: Box
    fileprivate var stored: any Stored { box }
    public init() { box = Box(nil, false) }
    public init(wrappedValue: Value) { box = Box(wrappedValue, false) }
    public init(indexed: Bool) { box = Box(nil, false) }
    public init(wrappedValue: Value, indexed: Bool) { box = Box(wrappedValue, false) }
    public init(primaryKey: Bool) { box = Box(nil, primaryKey) }
    public init(wrappedValue: Value, primaryKey: Bool) { box = Box(wrappedValue, primaryKey) }
    public init(originProperty: String) { box = Box(nil, false, originProperty) }
    @available(*, unavailable, message: "@Persisted can only be used as a property on a Realm object")
    public var wrappedValue: Value { get { fatalError() } set { fatalError() } }
    public static subscript<Owner: ObjectBase>(_enclosingInstance owner: Owner, wrapped _: ReferenceWritableKeyPath<Owner, Value>, storage storage: ReferenceWritableKeyPath<Owner, Self>) -> Value {
        get {
            let box = owner[keyPath: storage].box
            if let origin = box.origin, let links = box.now as? any Linking { links.point(to: owner, origin) }
            return box.now
        }
        set { owner.objectWillChange.send(); owner[keyPath: storage].box.value = newValue }
    }
}
extension Persisted: Decodable where Value: Decodable { public init(from decoder: any Decoder) throws { self.init(wrappedValue: try Value(from: decoder)) } }
extension Persisted: Encodable where Value: Encodable { public func encode(to encoder: any Encoder) throws { try box.now.encode(to: encoder) } }
extension KeyedDecodingContainer {
    public func decode<T: Decodable & ExpressibleByNilLiteral>(_ type: Persisted<T>.Type, forKey key: Key) throws -> Persisted<T> { try decodeIfPresent(type, forKey: key) ?? Persisted(wrappedValue: nil) }
}

// MARK: - Collections

private protocol ObjectHolder: AnyObject { var heldObjects: [ObjectBase] { get }; var heldPrint: String { get }; func fill(_ values: [Any]) }
private protocol Linking { func point(to owner: ObjectBase, _ origin: String) }

/// A place in an object's collection or a query's answer.
public protocol RealmCollection: RandomAccessCollection, ThreadConfined, MotuElements, CustomStringConvertible where Element: RealmCollectionValue, Index == Int { var motuStore: _Store? { get } }
public struct _Store { fileprivate let store: Store }
private func ordered<E>(_ all: [E], _ by: [SortDescriptor]) -> [E] {
    all.enumerated().sorted { a, b in
        for d in by {
            let x = keyed(a.element, d.keyPath), y = keyed(b.element, d.keyPath), o = MotuValues.compare(x, y)
            if o != .orderedSame { return (o == .orderedAscending) == d.ascending }
        }
        return a.offset < b.offset
    }.map(\.element)
}
private func keyed(_ e: Any, _ path: String) -> Any? { path == "self" ? e : path.split(separator: ".").reduce(Optional(e)) { now, part in (now as? ObjectBase)?.value(forKey: String(part)) } }
private func number(_ v: Any?) -> Double? { (v as? NSNumber)?.doubleValue ?? (v as? Int).map(Double.init) ?? (v as? Double) ?? (v as? Float).map(Double.init) ?? (v as? Date)?.timeIntervalSinceReferenceDate }

extension RealmCollection {
    public var realm: Realm? { motuStore.map { Realm($0.store) } }
    public var motuElements: [Any] { map { $0 } }
    public var isInvalidated: Bool { false }
    public var isFrozen: Bool { false }
    public var startIndex: Int { 0 }
    public var description: String { "\(Self.self) (\n" + map { "\t\($0)" }.joined(separator: ",\n") + "\n)" }
    public func freeze() -> Self { self }
    public func thaw() -> Self? { self }
    private func answer(_ change: @escaping ([Element]) -> [Element]) -> Results<Element> { Results(motuStore?.store) { change(Array(self)) } }
    public func filter(_ predicateFormat: String, _ args: Any...) -> Results<Element> { filter(NSPredicate(format: predicateFormat, argumentArray: args)) }
    public func filter(_ predicate: NSPredicate) -> Results<Element> { answer { $0.filter { predicate.evaluate(with: $0) } } }
    public func `where`(_ isIncluded: @escaping (Query<Element>) -> Query<Bool>) -> Results<Element> { answer { $0.filter { isIncluded(Query($0)).value == true } } }
    public func sorted(byKeyPath keyPath: String, ascending: Bool = true) -> Results<Element> { sorted(by: [SortDescriptor(keyPath: keyPath, ascending: ascending)]) }
    public func sorted<V>(by keyPath: KeyPath<Element, V>, ascending: Bool = true) -> Results<Element> { answer { $0.enumerated().sorted { a, b in
        let o = MotuValues.compare(unwrapped(a.element[keyPath: keyPath]), unwrapped(b.element[keyPath: keyPath])); return o == .orderedSame ? a.offset < b.offset : (o == .orderedAscending) == ascending
    }.map(\.element) } }
    public func sorted<S: Sequence>(by descriptors: S) -> Results<Element> where S.Element == SortDescriptor { let by = Array(descriptors); return answer { ordered($0, by) } }
    public func distinct<S: Sequence>(by keyPaths: S) -> Results<Element> where S.Element == String { let paths = Array(keyPaths); return answer { var seen = Set<String>(); return $0.filter { e in seen.insert(paths.map { "\(keyed(e, $0) ?? "-")" }.joined(separator: "|")).inserted } } }
    public func index(matching predicate: NSPredicate) -> Int? { firstIndex { predicate.evaluate(with: $0) } }
    public func index(matching predicateFormat: String, _ args: Any...) -> Int? { index(matching: NSPredicate(format: predicateFormat, argumentArray: args)) }
    public func value(forKey key: String) -> Any? { map { keyed($0, key) as Any } }
    public func min<T>(ofProperty p: String) -> T? { compactMap { keyed($0, p) }.min { MotuValues.compare($0, $1) == .orderedAscending } as? T }
    public func max<T>(ofProperty p: String) -> T? { compactMap { keyed($0, p) }.max { MotuValues.compare($0, $1) == .orderedAscending } as? T }
    private func total(_ p: String) -> Double { compactMap { number(keyed($0, p)) }.reduce(0, +) }
    public func sum<T: Numeric>(ofProperty p: String) -> T { let t = total(p); return (T.self == Int.self ? Int(t) as? T : T.self == Float.self ? Float(t) as? T : t as? T) ?? .zero }
    public func average<T>(ofProperty p: String) -> T? { isEmpty ? nil : (T.self == Float.self ? Float(total(p) / Double(count)) as? T : (total(p) / Double(count)) as? T) }

    /// Told of what is there now, then of each change written.
    public func observe(keyPaths: [String]? = nil, on queue: DispatchQueue? = nil, _ block: @escaping (RealmCollectionChange<Self>) -> Void) -> NotificationToken {
        func now() -> [(id: String, print: String)] { map { e in (e as? ObjectBase).map { ("\(ObjectIdentifier($0))", $0.fingerprint) } ?? ("\(e)", "") } }
        var last = now(); let me = self, on = queue ?? .main, token = Store.watching(motuStore?.store) {
            let next = now(), old = Dictionary(last.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { a, _ in a }), new = Set(next.map(\.id))
            let gone = last.indices.filter { !new.contains(last[$0].id) }, came = next.indices.filter { old[next[$0].id] == nil }
            let changed = next.indices.filter { i in old[next[i].id].map { last[$0].print != next[i].print } ?? false }
            last = next
            if !(gone.isEmpty && came.isEmpty && changed.isEmpty) { block(.update(me, deletions: gone, insertions: came, modifications: changed)) }
        }
        on.async { if token.stop != nil { block(.initial(me)) } }
        return token
    }
    public var collectionPublisher: AnyPublisher<Self, any Error> {
        let subject = CurrentValueSubject<Self, any Error>(self), token = observe { change in if case .update(let c, _, _, _) = change { subject.send(c) } }
        return subject.handleEvents(receiveCancel: { token.invalidate() }).eraseToAnyPublisher()
    }
}
public enum RealmCollectionChange<CollectionType> { case initial(CollectionType), update(CollectionType, deletions: [Int], insertions: [Int], modifications: [Int]), error(any Error) }
public struct SortDescriptor: Equatable, Hashable, Sendable, ExpressibleByStringLiteral {
    public let keyPath: String, ascending: Bool
    public init(keyPath: String, ascending: Bool = true) { self.keyPath = keyPath; self.ascending = ascending }
    public init(stringLiteral value: String) { self.init(keyPath: value) }
    public func reversed() -> SortDescriptor { SortDescriptor(keyPath: keyPath, ascending: !ascending) }
}

/// The answer to a question, asked again each time it is read.
public struct Results<Element: RealmCollectionValue>: RealmCollection, Equatable {
    fileprivate let ask: () -> [Element], store: Store?
    fileprivate init(_ store: Store?, _ ask: @escaping () -> [Element]) { self.store = store; self.ask = ask }
    public var motuStore: _Store? { store.map(_Store.init) }
    public var endIndex: Int { ask().count }
    public var count: Int { ask().count }
    public var first: Element? { ask().first }
    public var last: Element? { ask().last }
    public subscript(i: Int) -> Element { ask()[i] }
    public func makeIterator() -> IndexingIterator<[Element]> { ask().makeIterator() }
    public static func == (a: Results, b: Results) -> Bool { a.ask() == b.ask() }
}
extension Results: Encodable where Element: Encodable { public func encode(to encoder: any Encoder) throws { try ask().encode(to: encoder) } }
public typealias AnyRealmCollection<Element: RealmCollectionValue> = Results<Element>
extension Results { public init<C: RealmCollection>(_ c: C) where C.Element == Element { self.init(c.motuStore?.store) { Array(c) } } }

public final class List<Element: RealmCollectionValue>: RealmCollection, MutableCollection, RangeReplaceableCollection, ObjectHolder, _Persistable, Hashable, ObservableObject {
    private var all: [Element] = []
    public let objectWillChange = ObservableObjectPublisher()
    public init() {}
    public static func _realmDefault() -> List { List() }
    fileprivate var heldObjects: [ObjectBase] { all.compactMap { $0 as? ObjectBase } }
    fileprivate var heldPrint: String { all.map { e in (e as? ObjectBase).map { "\(ObjectIdentifier($0))" } ?? "\(e)" }.joined(separator: ",") }
    fileprivate func fill(_ values: [Any]) { all = values.compactMap { $0 as? Element } }
    public var motuStore: _Store? { heldObjects.first?.home.map(_Store.init) ?? Store.last.map(_Store.init) }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> Element { get { all[i] } set { objectWillChange.send(); all[i] = newValue } }
    public func replaceSubrange<C: Collection>(_ range: Range<Int>, with new: C) where C.Element == Element { objectWillChange.send(); all.replaceSubrange(range, with: new) }
    public func append(_ e: Element) { objectWillChange.send(); all.append(e) }
    public func append<S: Sequence>(objectsIn s: S) where S.Element == Element { objectWillChange.send(); all.append(contentsOf: s) }
    public func insert(_ e: Element, at i: Int) { objectWillChange.send(); all.insert(e, at: i) }
    @discardableResult public func remove(at i: Int) -> Element { objectWillChange.send(); return all.remove(at: i) }
    public func removeAll() { objectWillChange.send(); all.removeAll() }
    public func removeAll(keepingCapacity: Bool) { removeAll() }
    public func removeFirst(_ n: Int = 1) { objectWillChange.send(); all.removeFirst(n) }
    public func removeLast(_ n: Int = 1) { objectWillChange.send(); all.removeLast(n) }
    public func remove(atOffsets offsets: IndexSet) { objectWillChange.send(); for i in offsets.reversed() { all.remove(at: i) } }
    public func move(fromOffsets offsets: IndexSet, toOffset to: Int) { objectWillChange.send(); all.move(fromOffsets: offsets, toOffset: to) }
    public func move(from: Int, to: Int) { objectWillChange.send(); all.insert(all.remove(at: from), at: to) }
    public func swapAt(_ a: Int, _ b: Int) { objectWillChange.send(); all.swapAt(a, b) }
    public func replace(index: Int, object: Element) { self[index] = object }
    public func index(of e: Element) -> Int? { all.firstIndex(of: e) }
    public static func == (a: List, b: List) -> Bool { a === b || a.all == b.all }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
}
extension List: Decodable where Element: Decodable { public convenience init(from decoder: any Decoder) throws { self.init(); append(objectsIn: try [Element](from: decoder)) } }
extension List: Encodable where Element: Encodable { public func encode(to encoder: any Encoder) throws { try Array(self).encode(to: encoder) } }

public final class MutableSet<Element: RealmCollectionValue>: RealmCollection, ObjectHolder, _Persistable {
    private var all: [Element] = []
    public init() {}
    public static func _realmDefault() -> MutableSet { MutableSet() }
    fileprivate var heldObjects: [ObjectBase] { all.compactMap { $0 as? ObjectBase } }
    fileprivate var heldPrint: String { "\(all.map(\.hashValue))" }
    fileprivate func fill(_ values: [Any]) { all = []; insert(objectsIn: values.compactMap { $0 as? Element }) }
    public var motuStore: _Store? { Store.last.map(_Store.init) }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> Element { all[i] }
    public func contains(_ e: Element) -> Bool { all.contains(e) }
    public func insert(_ e: Element) { if !all.contains(e) { all.append(e) } }
    public func insert<S: Sequence>(objectsIn s: S) where S.Element == Element { s.forEach(insert) }
    public func remove(_ e: Element) { all.removeAll { $0 == e } }
    public func removeAll() { all = [] }
}
public final class Map<Key: Hashable, Value: RealmCollectionValue>: Sequence, _Persistable {
    private var all: [Key: Value] = [:]
    public init() {}
    public static func _realmDefault() -> Map { Map() }
    public subscript(key: Key) -> Value? { get { all[key] } set { all[key] = newValue } }
    public var keys: [Key] { Array(all.keys) }
    public var values: [Value] { Array(all.values) }
    public var count: Int { all.count }
    public func removeObject(for key: Key) { all[key] = nil }
    public func setValue(_ value: Any?, forKey key: String) { if let key = key as? Key { all[key] = value as? Value } }
    public func updateValue(_ value: Value, forKey key: Key) { all[key] = value }
    public func object(forKey key: Key) -> Value? { all[key] }
    public func removeAll() { all = [:] }
    public func makeIterator() -> AnyIterator<(key: Key, value: Value)> { var i = all.makeIterator(); return AnyIterator { i.next().map { (key: $0.key, value: $0.value) } } }
}
/// The objects that hold this one in the property named.
public final class LinkingObjects<Element: ObjectBase & RealmCollectionValue>: RealmCollection, _Persistable, Linking {
    private weak var owner: ObjectBase?
    private var origin = ""
    public init() {}
    public init(fromType: Element.Type, property: String) { origin = property }
    public static func _realmDefault() -> LinkingObjects { LinkingObjects() }
    fileprivate func point(to owner: ObjectBase, _ origin: String) { self.owner = owner; self.origin = origin }
    private var all: [Element] {
        guard let owner, let store = owner.home else { return [] }
        return store.all(Element.self).filter { e in
            guard let v = e.value(forKey: origin) else { return false }
            return (v as? ObjectBase) === owner || (v as? any ObjectHolder)?.heldObjects.contains { $0 === owner } == true
        }
    }
    public var motuStore: _Store? { owner?.home.map(_Store.init) }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> Element { all[i] }
}
public final class RealmOptional<Value: Hashable>: _Persistable {
    public var value: Value?
    public init(_ value: Value? = nil) { self.value = value }
    public static func _realmDefault() -> RealmOptional { RealmOptional() }
}
@propertyWrapper public final class RealmProperty<Value>: CustomStringConvertible {
    public var value: Value
    public var wrappedValue: Value { get { value } set { value = newValue } }
    public init(wrappedValue: Value) { value = wrappedValue }
    public convenience init<T>() where Value == T? { self.init(wrappedValue: nil) }
    public var description: String { "\(value)" }
}

// MARK: - Type-safe questions

/// A question about an object, asked of the object itself.
@dynamicMemberLookup public struct Query<T> {
    let value: T?
    init(_ value: T?) { self.value = value }
    public subscript<V>(dynamicMember member: KeyPath<T, V>) -> Query<V> { Query<V>(value.map { $0[keyPath: member] }) }
    public subscript<W, V>(dynamicMember member: KeyPath<W, V>) -> Query<V> where T == W? { Query<V>(value.flatMap { $0 }.map { $0[keyPath: member] }) }
}
extension Query where T: Equatable {
    public static func == (a: Query, b: T) -> Query<Bool> { .init(a.value == b) }
    public static func == (a: Query, b: Query) -> Query<Bool> { .init(a.value == b.value) }
    public static func != (a: Query, b: T) -> Query<Bool> { .init(a.value != b) }
    public static func != (a: Query, b: Query) -> Query<Bool> { .init(a.value != b.value) }
    public func `in`<C: Sequence>(_ all: C) -> Query<Bool> where C.Element == T { .init(value.map { v in all.contains(v) }) }
}
extension Query where T: Comparable {
    public static func < (a: Query, b: T) -> Query<Bool> { .init(a.value.map { $0 < b }) }
    public static func > (a: Query, b: T) -> Query<Bool> { .init(a.value.map { $0 > b }) }
    public static func <= (a: Query, b: T) -> Query<Bool> { .init(a.value.map { $0 <= b }) }
    public static func >= (a: Query, b: T) -> Query<Bool> { .init(a.value.map { $0 >= b }) }
    public func contains(_ range: Range<T>) -> Query<Bool> { .init(value.map(range.contains)) }
    public func contains(_ range: ClosedRange<T>) -> Query<Bool> { .init(value.map(range.contains)) }
}
extension Query {
    public static func < <W: Comparable>(a: Query, b: W) -> Query<Bool> where T == W? { .init(a.value.flatMap { $0 }.map { $0 < b }) }
    public static func > <W: Comparable>(a: Query, b: W) -> Query<Bool> where T == W? { .init(a.value.flatMap { $0 }.map { $0 > b }) }
    public static func <= <W: Comparable>(a: Query, b: W) -> Query<Bool> where T == W? { .init(a.value.flatMap { $0 }.map { $0 <= b }) }
    public static func >= <W: Comparable>(a: Query, b: W) -> Query<Bool> where T == W? { .init(a.value.flatMap { $0 }.map { $0 >= b }) }
}
extension Query where T == Bool {
    public static prefix func ! (a: Query) -> Query { .init(!(a.value ?? false)) }
    public static func && (a: Query, b: Query) -> Query { .init((a.value ?? false) && (b.value ?? false)) }
    public static func || (a: Query, b: Query) -> Query { .init((a.value ?? false) || (b.value ?? false)) }
}
public struct StringOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let caseInsensitive = Self(rawValue: 1), diacriticInsensitive = Self(rawValue: 2) }
public protocol _Text { var _text: String? { get } }
extension String: _Text { public var _text: String? { self } }
extension Optional: _Text where Wrapped == String { public var _text: String? { self } }
extension Query where T: _Text {
    private func ask(_ s: String, _ o: StringOptions, _ more: String.CompareOptions) -> Query<Bool> {
        guard let text = value?._text else { return .init(false) }
        return .init(text.range(of: s, options: [more, o.contains(.caseInsensitive) ? .caseInsensitive : [], o.contains(.diacriticInsensitive) ? .diacriticInsensitive : []]) != nil)
    }
    public func contains(_ s: String, options: StringOptions = []) -> Query<Bool> { ask(s, options, []) }
    public func starts(with s: String, options: StringOptions = []) -> Query<Bool> { ask(s, options, .anchored) }
    public func ends(with s: String, options: StringOptions = []) -> Query<Bool> { ask(s, options, [.anchored, .backwards]) }
    public func equals(_ s: String, options: StringOptions = []) -> Query<Bool> { value?._text?.count == s.count ? ask(s, options, .anchored) : .init(false) }
}
extension Query where T: RealmCollection { public func contains(_ e: T.Element) -> Query<Bool> { .init(value.map { $0.contains { $0 == e } }) }; public var count: Query<Int> { .init(value?.count) } }

// MARK: - The database

fileprivate final class Store: @unchecked Sendable {
    nonisolated(unsafe) static var all: [String: Store] = [:]
    nonisolated(unsafe) static var last: Store?
    static func named(_ name: String) -> Store { if let s = all[name] { last = s; return s }; let s = Store(); all[name] = s; last = s; return s }
    let changed = NSRecursiveLock()
    var objects: [ObjectIdentifier: [Object]] = [:], writing = false, undo: [ObjectIdentifier: [Object]] = [:]
    var watchers: [Int: () -> Void] = [:], next = 0

    func all<T>(_ type: T.Type) -> [T] { objects.values.flatMap { $0 }.isEmpty ? [] : (objects[ObjectIdentifier(type)] as? [T]) ?? [] }
    func add(_ o: ObjectBase, replacing: Bool) {
        guard o.home !== self else { return }
        o.home = self; o.gone = false
        for held in o.held { add(held, replacing: true) }
        guard let o = o as? Object else { return }
        let id = ObjectIdentifier(type(of: o))
        if let key = o.key, let i = objects[id]?.firstIndex(where: { $0.key == key }) {
            precondition(replacing, "Attempting to create an object of type '\(type(of: o))' with an existing primary key value '\(key)'.")
            // The one that is there takes the new one's values, where they can be written; else the new one takes its place.
            let there = objects[id]![i]
            if there.properties.allSatisfy({ $0.box != nil }) { there.objectWillChange.send(); there.take(o); return }
            there.gone = true; objects[id]![i] = o
        } else { objects[id, default: []].append(o) }
    }
    func remove(_ o: ObjectBase) {
        guard let o = o as? Object else { return }
        o.gone = true; o.home = nil; objects[ObjectIdentifier(type(of: o))]?.removeAll { $0 === o }
        for other in objects.values.joined() { for p in other.properties where p.box?.origin == nil { if let list = unwrapped(p.value) as? any ObjectHolder, list.heldObjects.contains(where: { $0 === o }) { list.fill(list.heldObjects.filter { $0 !== o }) } } }
    }
    func tell() { let all = watchers.sorted { $0.key < $1.key }.map(\.value); DispatchQueue.main.async { all.forEach { $0() } } }
    static func watching(_ store: Store?, _ block: @escaping () -> Void) -> NotificationToken {
        guard let store = store ?? last else { return NotificationToken {} }
        store.next += 1; let id = store.next; store.watchers[id] = block
        return NotificationToken { [weak store] in store?.watchers[id] = nil }
    }
}
public final class NotificationToken: NSObject, @unchecked Sendable {
    fileprivate var stop: (() -> Void)?
    fileprivate init(_ stop: @escaping () -> Void) { self.stop = stop }
    public func invalidate() { stop?(); stop = nil }
    deinit { stop?() }
}
public typealias MigrationBlock = (_ migration: Migration, _ oldSchemaVersion: UInt64) -> Void
/// Nothing was kept, so nothing is ever moved to a new version.
public final class Migration {
    public typealias MigrationObject = Object
    public func enumerateObjects(ofType typeName: String, _ block: (_ oldObject: MigrationObject?, _ newObject: MigrationObject?) -> Void) {}
    @discardableResult public func create(_ typeName: String, value: Any = [String: Any]()) -> MigrationObject { Object() }
    public func delete(_ object: MigrationObject) {}
    @discardableResult public func deleteData(forType typeName: String) -> Bool { false }
    public func renameProperty(onType typeName: String, from oldName: String, to newName: String) {}
}

public struct Realm: @unchecked Sendable, Equatable {
    public struct Configuration: @unchecked Sendable {
        nonisolated(unsafe) public static var defaultConfiguration = Configuration()
        public var fileURL: URL?, inMemoryIdentifier: String?, encryptionKey: Data?, readOnly: Bool, schemaVersion: UInt64, migrationBlock: MigrationBlock?, deleteRealmIfMigrationNeeded: Bool, objectTypes: [ObjectBase.Type]?
        public var shouldCompactOnLaunch: ((Int, Int) -> Bool)?
        public init(fileURL: URL? = URL.documentsDirectory.appending(path: "default.realm"), inMemoryIdentifier: String? = nil, encryptionKey: Data? = nil, readOnly: Bool = false, schemaVersion: UInt64 = 0, migrationBlock: MigrationBlock? = nil, deleteRealmIfMigrationNeeded: Bool = false, shouldCompactOnLaunch: ((Int, Int) -> Bool)? = nil, objectTypes: [ObjectBase.Type]? = nil) {
            self.fileURL = inMemoryIdentifier == nil ? fileURL : nil; self.inMemoryIdentifier = inMemoryIdentifier; self.encryptionKey = encryptionKey; self.readOnly = readOnly; self.schemaVersion = schemaVersion
            self.migrationBlock = migrationBlock; self.deleteRealmIfMigrationNeeded = deleteRealmIfMigrationNeeded; self.shouldCompactOnLaunch = shouldCompactOnLaunch; self.objectTypes = objectTypes
        }
    }
    public enum UpdatePolicy: Int, Sendable { case error = 1, modified = 3, all = 2 }
    public enum Notification: String, Sendable { case didChange = "RLMRealmDidChangeNotification", refreshRequired = "RLMRealmRefreshRequiredNotification" }
    public struct Error: Swift.Error, Equatable, Sendable {
        public enum Code: Int, Sendable { case fail = 1, fileAccess, filePermissionDenied, fileExists, fileNotFound, incompatibleLockFile = 8, fileFormatUpgradeRequired, addressSpaceExhausted, schemaMismatch }
        public let code: Code
        init(_ code: Code) { self.code = code }
        public static let fail = Code.fail, fileAccess = Code.fileAccess, fileNotFound = Code.fileNotFound, schemaMismatch = Code.schemaMismatch
    }
    fileprivate let store: Store
    public let configuration: Configuration
    fileprivate init(_ store: Store) { self.store = store; configuration = .defaultConfiguration }
    public init(queue: DispatchQueue? = nil) throws { try self.init(configuration: .defaultConfiguration) }
    public init(configuration: Configuration, queue: DispatchQueue? = nil) throws { store = .named(configuration.inMemoryIdentifier.map { "memory " + $0 } ?? configuration.fileURL?.path ?? ""); self.configuration = configuration }
    public init(fileURL: URL) throws { var c = Configuration.defaultConfiguration; c.fileURL = fileURL; try self.init(configuration: c) }
    public init(configuration: Configuration = .defaultConfiguration, actor: any Actor) async throws { try self.init(configuration: configuration) }
    public init(configuration: Configuration = .defaultConfiguration, downloadBeforeOpen: OpenBehavior) async throws { try self.init(configuration: configuration) }
    public enum OpenBehavior: Sendable { case never, once, always }
    public static func == (a: Realm, b: Realm) -> Bool { a.store === b.store }
    public static func asyncOpen(configuration: Configuration = .defaultConfiguration, callbackQueue: DispatchQueue = .main, callback: @escaping (Result<Realm, any Swift.Error>) -> Void) { callbackQueue.async { callback(Result { try Realm(configuration: configuration) }) } }
    public static func deleteFiles(for config: Configuration) throws -> Bool { Store.all.removeValue(forKey: config.fileURL?.path ?? "") != nil }
    public static func performMigration(for configuration: Configuration = .defaultConfiguration) throws {}

    public var isInWriteTransaction: Bool { store.writing }
    public var isEmpty: Bool { store.objects.values.allSatisfy(\.isEmpty) }
    public var isFrozen: Bool { false }
    public var autorefresh: Bool { get { true } nonmutating set {} }
    @discardableResult public func write<R>(withoutNotifying tokens: [NotificationToken] = [], _ block: () throws -> R) throws -> R {
        beginWrite(); do { let r = try block(); if store.writing { try commitWrite() }; return r } catch { if store.writing { cancelWrite() }; throw error }
    }
    @discardableResult public func asyncWrite<R>(_ block: () throws -> R) async throws -> R { try write(block) }
    @discardableResult public func writeAsync(_ block: @escaping () -> Void, onComplete: ((_ error: (any Swift.Error)?) -> Void)? = nil) -> UInt32 { let me = self; DispatchQueue.main.async { do { try me.write(block); onComplete?(nil) } catch { onComplete?(error) } }; return 0 }
    public func beginWrite() { store.changed.lock(); precondition(!store.writing, "The Realm is already in a write transaction"); store.writing = true; store.undo = store.objects }
    public func commitWrite(withoutNotifying tokens: [NotificationToken] = []) throws { sweep(); store.writing = false; store.undo = [:]; store.changed.unlock(); store.tell() }
    public func cancelWrite() { store.objects = store.undo; store.undo = [:]; store.writing = false; store.changed.unlock() }
    /// What was put in an object that is stored is stored too.
    private func sweep() { for o in store.objects.values.joined() { for held in o.held where held.home == nil && !held.gone { store.add(held, replacing: true) } } }
    private func check() { precondition(store.writing, "Can only add, remove, or create objects in a Realm in a write transaction - call beginWriteTransaction on an RLMRealm instance first.") }

    public func add(_ object: Object, update: UpdatePolicy = .error) { check(); store.add(object, replacing: update != .error) }
    public func add<S: Sequence>(_ objects: S, update: UpdatePolicy = .error) where S.Element: Object { objects.forEach { add($0, update: update) } }
    @discardableResult public func create<T: Object>(_ type: T.Type, value: Any = [String: Any](), update: UpdatePolicy = .error) -> T {
        let made = T(); made.take(value); add(made, update: update)
        return made.key.flatMap { object(ofType: type, forPrimaryKey: $0) } ?? made
    }
    public func delete(_ object: ObjectBase) { check(); store.remove(object) }
    public func delete<S: Sequence>(_ objects: S) where S.Element: ObjectBase { Array(objects).forEach(delete) }
    public func deleteAll() { check(); for o in Array(store.objects.values.joined()) { o.gone = true; o.home = nil }; store.objects = [:] }
    public func objects<T: RealmFetchable>(_ type: T.Type) -> Results<T> { let store = store; return Results(store) { store.all(type) } }
    public func object<T: Object, K>(ofType type: T.Type, forPrimaryKey key: K) -> T? { guard let key = unwrapped(key) as? AnyHashable else { return nil }; return store.all(type).first { $0.key == key } }
    public func observe(_ block: @escaping (_ notification: Notification, _ realm: Realm) -> Void) -> NotificationToken { let me = self; return Store.watching(store) { block(.didChange, me) } }
    @discardableResult public func refresh() -> Bool { true }
    @discardableResult public func asyncRefresh() async -> Bool { true }
    public func invalidate() {}
    public func freeze() -> Realm { self }
    public func thaw() -> Realm { self }
    public func resolve<T: ThreadConfined>(_ reference: ThreadSafeReference<T>) -> T? { reference.value }
    public func writeCopy(toFile fileURL: URL, encryptionKey: Data? = nil) throws { try Data().write(to: fileURL) }
}
public protocol RealmFetchable: RealmCollectionValue {}
extension Object: RealmFetchable {}
public final class ThreadSafeReference<Confined: ThreadConfined>: @unchecked Sendable { fileprivate let value: Confined; public init(to value: Confined) { self.value = value } }

// MARK: - In a view

private struct RealmConfigurationKey: EnvironmentKey { static var defaultValue: Realm.Configuration { .defaultConfiguration } }
extension EnvironmentValues {
    public var realmConfiguration: Realm.Configuration { get { self[RealmConfigurationKey.self] } set { self[RealmConfigurationKey.self] = newValue } }
    public var realm: Realm { get { try! Realm(configuration: realmConfiguration) } set { realmConfiguration = newValue.configuration } }
}
private final class Watcher: ObservableObject {
    var token: NotificationToken?, store: Store?
    func watch(_ s: Store) { guard store !== s else { return }; store = s; token = Store.watching(s) { [weak self] in self?.objectWillChange.send() } }
}
private func writing(_ store: Store?, _ change: () -> Void) { guard let store, !store.writing else { change(); return }; try? Realm(store).write(change) }

@MainActor @propertyWrapper public struct ObservedResults<Element: Object & Identifiable>: DynamicProperty {
    @StateObject private var watcher = Watcher()
    @Environment(\.realmConfiguration) private var environment
    private let given: Realm.Configuration?, predicate: NSPredicate?, isIncluded: ((Query<Element>) -> Query<Bool>)?, order: SortDescriptor?
    public init(_ type: Element.Type, configuration: Realm.Configuration? = nil, filter: NSPredicate? = nil, keyPaths: [String]? = nil, sortDescriptor: SortDescriptor? = nil) { given = configuration; predicate = filter; isIncluded = nil; order = sortDescriptor }
    public init(_ type: Element.Type, configuration: Realm.Configuration? = nil, where isIncluded: @escaping (Query<Element>) -> Query<Bool>, keyPaths: [String]? = nil, sortDescriptor: SortDescriptor? = nil) { given = configuration; predicate = nil; self.isIncluded = isIncluded; order = sortDescriptor }
    public var wrappedValue: Results<Element> {
        let realm = try! Realm(configuration: given ?? environment); watcher.watch(realm.store)
        var r = realm.objects(Element.self)
        if let predicate { r = r.filter(predicate) }; if let isIncluded { r = r.where(isIncluded) }; if let order { r = r.sorted(by: [order]) }
        return r
    }
    public var projectedValue: Self { self }
    public func append(_ e: Element) { let r = wrappedValue; writing(r.store) { r.store?.add(e, replacing: false) } }
    public func remove(_ e: Element) { let r = wrappedValue; writing(r.store) { r.store?.remove(e) } }
    public func remove(atOffsets offsets: IndexSet) { let r = wrappedValue, gone = offsets.map { r[$0] }; writing(r.store) { gone.forEach { r.store?.remove($0) } } }
}
@MainActor @propertyWrapper public struct ObservedRealmObject<ObjectType: ObservableObject>: DynamicProperty {
    @ObservedObject private var object: ObjectType
    public init(wrappedValue: ObjectType) { _object = ObservedObject(wrappedValue: wrappedValue) }
    public var wrappedValue: ObjectType { get { object } set { object = newValue } }
    public var projectedValue: Wrapper { Wrapper(object: object) }
    @MainActor @dynamicMemberLookup public struct Wrapper {
        let object: ObjectType
        public subscript<V>(dynamicMember path: ReferenceWritableKeyPath<ObjectType, V>) -> Binding<V> {
            let object = object; return Binding(get: { object[keyPath: path] }, set: { v in writing((object as? ObjectBase)?.home) { object[keyPath: path] = v } })
        }
    }
}
@MainActor @propertyWrapper public struct StateRealmObject<ObjectType: ObservableObject>: DynamicProperty {
    @StateObject private var object: ObjectType
    public init(wrappedValue: @autoclosure @escaping () -> ObjectType) { _object = StateObject(wrappedValue: wrappedValue()) }
    public var wrappedValue: ObjectType { object }
    public var projectedValue: ObservedRealmObject<ObjectType>.Wrapper { .init(object: object) }
}
extension Binding where Value: RealmCollection {
    @MainActor public func append<T>(_ e: T) where Value == List<T> { let l = wrappedValue; writing(l.motuStore?.store) { l.append(e) } }
    @MainActor public func remove<T>(at i: Int) where Value == List<T> { let l = wrappedValue; writing(l.motuStore?.store) { l.remove(at: i) } }
    @MainActor public func remove<T>(atOffsets offsets: IndexSet) where Value == List<T> { let l = wrappedValue; writing(l.motuStore?.store) { l.remove(atOffsets: offsets) } }
    @MainActor public func move<T>(fromOffsets offsets: IndexSet, toOffset to: Int) where Value == List<T> { let l = wrappedValue; writing(l.motuStore?.store) { l.move(fromOffsets: offsets, toOffset: to) } }
}

/// What one thread hands to another: the object itself here, where none belongs to a thread.
@propertyWrapper public struct ThreadSafe<T> {
    public var wrappedValue: T?
    public init(wrappedValue: T?) { self.wrappedValue = wrappedValue }
    public var projectedValue: ThreadSafe<T> { self }
}

public struct Property: CustomStringConvertible {
    public let name: String, isPrimaryKey: Bool, isOptional: Bool
    public var description: String { name }
}
public struct ObjectSchema: CustomStringConvertible {
    public let className: String, properties: [Property]
    public var primaryKeyProperty: Property? { properties.first { $0.isPrimaryKey } }
    public subscript(name: String) -> Property? { properties.first { $0.name == name } }
    public var description: String { className }
}
