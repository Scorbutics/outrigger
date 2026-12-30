// Firebase Realtime Database by its public documentation (FirebaseCore.swift says why): one tree of JSON kept in the app's
// memory, empty when the app starts, whose reads and observers answer from what the app itself has written.
@_exported import FirebaseCore
import Foundation

public enum DataEventType: Int, Sendable { case childAdded, childRemoved, childChanged, childMoved, value }
public typealias DatabaseHandle = UInt

/// A place in the tree and what is under it: nested dictionaries, no empty one kept (Firebase keeps no empty node).
struct Tree {
    var root: Any?
    static func get(_ value: Any?, _ path: ArraySlice<String>) -> Any? {
        guard let first = path.first else { return value }
        if let array = value as? [Any] { return Int(first).flatMap { array.indices.contains($0) ? get(array[$0], path.dropFirst()) : nil } }
        return get((value as? [String: Any])?[first], path.dropFirst())
    }
    static func setting(_ value: Any?, _ path: ArraySlice<String>, _ new: Any?) -> Any? {
        guard let first = path.first else {
            if let by = ((new as? [String: Any])?[".sv"] as? [String: Any])?["increment"] as? NSNumber { return NSNumber(value: ((value as? NSNumber)?.doubleValue ?? 0) + by.doubleValue) }
            return kept(new)
        }
        var node = value as? [String: Any] ?? (value as? [Any]).map { Dictionary(uniqueKeysWithValues: $0.enumerated().map { (String($0.offset), $0.element) }) } ?? [:]
        node[first] = setting(node[first], path.dropFirst(), new)
        return node.isEmpty ? nil : node
    }
    static func kept(_ value: Any?) -> Any? {
        guard let value, !(value is NSNull) else { return nil }
        if let now = value as? [String: Any] {
            if now[".sv"] as? String == "timestamp" { return NSNumber(value: Int64(Date().timeIntervalSince1970 * 1000)) }
            let node = now.compactMapValues(kept); return node.isEmpty ? nil : node
        }
        if let array = value as? [Any] { return array.isEmpty ? nil : array.map { kept($0) ?? NSNull() } }
        return value
    }
}

/// Keys that are whole numbers first, by number; then the others, by name.
func keyBefore(_ a: String, _ b: String) -> Bool {
    switch (Int32(a), Int32(b)) { case let (x?, y?): x < y; case (_?, nil): true; case (nil, _?): false; default: a < b }
}
/// Nothing, false, true, numbers, strings, then nodes: the documented order.
func rank(_ v: Any?) -> (Int, Double, String) {
    switch v {
    case nil, is NSNull: (0, 0, "")
    case let s as String: (4, 0, s)
    case let b as Bool where type(of: v!) == Bool.self: (b ? 2 : 1, 0, "")
    case let n as NSNumber: (3, n.doubleValue, "")
    case let n as any BinaryInteger: (3, Double(n), "")
    case let n as any BinaryFloatingPoint: (3, Double(n), "")
    default: (5, 0, "")
    }
}

open class Database: NSObject, @unchecked Sendable {
    nonisolated(unsafe) static var all: [String: Database] = [:]
    var tree = Tree()
    var observers: [(handle: UInt, query: DatabaseQuery, type: DataEventType, last: Any?, told: (DataSnapshot, String?) -> Void)] = []
    var next: UInt = 1
    public let app: FirebaseApp?
    init(_ app: FirebaseApp?) { self.app = app }
    static func at(_ url: String, _ app: FirebaseApp?) -> Database { if let d = all[url] { return d }; let d = Database(app); all[url] = d; return d }
    open class func database() -> Database { at("", FirebaseApp.app()) }
    open class func database(url: String) -> Database { at(url, FirebaseApp.app()) }
    open class func database(app: FirebaseApp) -> Database { at("", app) }
    open class func database(app: FirebaseApp, url: String) -> Database { at(url, app) }
    open func reference() -> DatabaseReference { DatabaseReference(self, []) }
    open func reference(withPath path: String) -> DatabaseReference { DatabaseReference(self, DatabaseReference.parts(path)) }
    open func reference(fromURL url: String) -> DatabaseReference { reference(withPath: URL(string: url)?.path ?? "") }
    open func purgeOutstandingWrites() {}
    open func goOffline() {}
    open func goOnline() {}
    open func useEmulator(withHost host: String, port: Int) {}
    open var isPersistenceEnabled = false
    open var persistenceCacheSizeBytes: UInt = 10 << 20
    open var callbackQueue: DispatchQueue = .main
    open class func setLoggingEnabled(_ enabled: Bool) {}
    open class func sdkVersion() -> String { "0" }

    func write(_ changes: [([String], Any?)]) {
        for (path, value) in changes { tree.root = Tree.setting(tree.root, path[...], value) }
        for i in observers.indices {
            let o = observers[i], now = o.query.snapshot(), before = o.last
            observers[i].last = now.value
            if same(before, now.value) { continue }
            tell(o.type, o.query, before, now, o.told)
        }
    }
    func same(_ a: Any?, _ b: Any?) -> Bool { NSDictionary(dictionary: ["v": a ?? NSNull()]).isEqual(NSDictionary(dictionary: ["v": b ?? NSNull()])) }
    func tell(_ type: DataEventType, _ query: DatabaseQuery, _ before: Any?, _ now: DataSnapshot, _ told: @escaping (DataSnapshot, String?) -> Void) {
        if type == .value { callbackQueue.async { told(now, nil) }; return }
        let was = DataSnapshot(query.ref, before, query.order), a = was.list, b = now.list
        var previous: String?
        for child in b {
            let old = a.first { $0.key == child.key }
            if (type == .childAdded && old == nil) || (type == .childChanged && old.map { !same($0.value, child.value) } ?? false) { let p = previous; callbackQueue.async { told(child, p) } }
            previous = child.key
        }
        if type == .childRemoved { for child in a where !b.contains(where: { $0.key == child.key }) { callbackQueue.async { told(child, nil) } } }
    }
}

enum Order { case priority, key, value, child([String]) }

open class DatabaseQuery: NSObject, @unchecked Sendable {
    let database_: Database, path: [String]
    var order = Order.priority, from: (value: Any?, key: String?, open: Bool)?, to: (value: Any?, key: String?, open: Bool)?, first: Int?, last: Int?
    init(_ d: Database, _ p: [String]) { database_ = d; path = p }
    open var ref: DatabaseReference { DatabaseReference(database_, path) }
    func with(_ change: (DatabaseQuery) -> Void) -> DatabaseQuery {
        let q = DatabaseQuery(database_, path); q.order = order; q.from = from; q.to = to; q.first = first; q.last = last; change(q); return q
    }
    open func queryLimited(toFirst n: UInt) -> DatabaseQuery { with { $0.first = Int(n) } }
    open func queryLimited(toLast n: UInt) -> DatabaseQuery { with { $0.last = Int(n) } }
    open func queryOrdered(byChild key: String) -> DatabaseQuery { with { $0.order = .child(DatabaseReference.parts(key)) } }
    open func queryOrderedByKey() -> DatabaseQuery { with { $0.order = .key } }
    open func queryOrderedByValue() -> DatabaseQuery { with { $0.order = .value } }
    open func queryOrderedByPriority() -> DatabaseQuery { with { $0.order = .priority } }
    open func queryStarting(atValue v: Any?) -> DatabaseQuery { with { $0.from = (v, nil, false) } }
    open func queryStarting(atValue v: Any?, childKey: String?) -> DatabaseQuery { with { $0.from = (v, childKey, false) } }
    open func queryStarting(afterValue v: Any?) -> DatabaseQuery { with { $0.from = (v, nil, true) } }
    open func queryStarting(afterValue v: Any?, childKey: String?) -> DatabaseQuery { with { $0.from = (v, childKey, true) } }
    open func queryEnding(atValue v: Any?) -> DatabaseQuery { with { $0.to = (v, nil, false) } }
    open func queryEnding(atValue v: Any?, childKey: String?) -> DatabaseQuery { with { $0.to = (v, childKey, false) } }
    open func queryEnding(beforeValue v: Any?) -> DatabaseQuery { with { $0.to = (v, nil, true) } }
    open func queryEnding(beforeValue v: Any?, childKey: String?) -> DatabaseQuery { with { $0.to = (v, childKey, true) } }
    open func queryEqual(toValue v: Any?) -> DatabaseQuery { with { $0.from = (v, nil, false); $0.to = (v, nil, false) } }
    open func queryEqual(toValue v: Any?, childKey: String?) -> DatabaseQuery { with { $0.from = (v, childKey, false); $0.to = (v, childKey, false) } }
    open func keepSynced(_ synced: Bool) {}

    func snapshot() -> DataSnapshot {
        let whole = DataSnapshot(ref, Tree.get(database_.tree.root, path[...]), order)
        guard from != nil || to != nil || first != nil || last != nil else { return whole }
        func compare(_ s: DataSnapshot, _ v: Any?, _ key: String?) -> Int {
            if case .key = order { let k = v as? String ?? ""; return s.key == k ? 0 : keyBefore(s.key, k) ? -1 : 1 }
            let a = rank(s.sorted(order)), b = rank(v)
            if a != b { return a < b ? -1 : 1 }
            guard let key else { return 0 }
            return s.key == key ? 0 : keyBefore(s.key, key) ? -1 : 1
        }
        var list = whole.list.filter { s in
            if let from { let c = compare(s, from.value, from.key); if c < 0 || from.open && c == 0 { return false } }
            if let to { let c = compare(s, to.value, to.key); if c > 0 || to.open && c == 0 { return false } }
            return true
        }
        if let first { list = Array(list.prefix(first)) }
        if let last { list = Array(list.suffix(last)) }
        return DataSnapshot(ref, list.isEmpty ? nil : Dictionary(uniqueKeysWithValues: list.map { ($0.key, $0.value ?? NSNull()) }), order)
    }

    @discardableResult open func observe(_ type: DataEventType, with block: @escaping (DataSnapshot) -> Void) -> UInt { observe(type, andPreviousSiblingKeyWith: { s, _ in block(s) }, withCancel: nil) }
    @discardableResult open func observe(_ type: DataEventType, with block: @escaping (DataSnapshot) -> Void, withCancel cancel: ((Error) -> Void)?) -> UInt { observe(type, andPreviousSiblingKeyWith: { s, _ in block(s) }, withCancel: cancel) }
    @discardableResult open func observe(_ type: DataEventType, andPreviousSiblingKeyWith block: @escaping (DataSnapshot, String?) -> Void) -> UInt { observe(type, andPreviousSiblingKeyWith: block, withCancel: nil) }
    @discardableResult open func observe(_ type: DataEventType, andPreviousSiblingKeyWith block: @escaping (DataSnapshot, String?) -> Void, withCancel cancel: ((Error) -> Void)?) -> UInt {
        let handle = database_.next, now = snapshot(); database_.next += 1
        database_.observers.append((handle, self, type, now.value, block))
        database_.tell(type, self, nil, now, block)
        return handle
    }
    open func observeSingleEvent(of type: DataEventType, with block: @escaping (DataSnapshot) -> Void) { observeSingleEvent(of: type, with: block, withCancel: nil) }
    open func observeSingleEvent(of type: DataEventType, with block: @escaping (DataSnapshot) -> Void, withCancel cancel: ((Error) -> Void)?) {
        let now = snapshot()
        if type == .value { database_.callbackQueue.async { block(now) } } else if type == .childAdded, let child = now.list.first { database_.callbackQueue.async { block(child) } }
    }
    open func observeSingleEventAndPreviousSiblingKey(of type: DataEventType) async -> (DataSnapshot, String?) { (snapshot(), nil) }
    open func getData(completion block: @escaping (Error?, DataSnapshot?) -> Void) { let now = snapshot(); database_.callbackQueue.async { block(nil, now) } }
    open func getData() async throws -> DataSnapshot { snapshot() }
    open func removeObserver(withHandle handle: UInt) { database_.observers.removeAll { $0.handle == handle } }
    open func removeAllObservers() { let p = path; database_.observers.removeAll { $0.query.path == p } }
}

open class DatabaseReference: DatabaseQuery, @unchecked Sendable {
    static func parts(_ path: String) -> [String] { path.split(separator: "/").map(String.init) }
    nonisolated(unsafe) static var made: Int64 = 0
    open override var ref: DatabaseReference { self }
    open var database: Database { database_ }
    open var key: String? { path.last }
    open var url: String { "https://localhost/" + path.joined(separator: "/") }
    open var root: DatabaseReference { DatabaseReference(database_, []) }
    open var parent: DatabaseReference? { path.isEmpty ? nil : DatabaseReference(database_, Array(path.dropLast())) }
    open func child(_ name: String) -> DatabaseReference { DatabaseReference(database_, path + Self.parts(name)) }
    /// A key later than every one made before it: the time, then a count, in the letters Firebase uses.
    open func childByAutoId() -> DatabaseReference {
        let letters = Array("-0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ_abcdefghijklmnopqrstuvwxyz")
        func text(_ n: Int64, _ count: Int) -> String { var n = n, s: [Character] = []; for _ in 0..<count { s.append(letters[Int(n % 64)]); n /= 64 }; return String(s.reversed()) }
        Self.made += 1
        return child(text(Int64(Date().timeIntervalSince1970 * 1000), 8) + text(Self.made, 12))
    }
    func done(_ block: ((Error?, DatabaseReference) -> Void)?) { if let block { database_.callbackQueue.async { block(nil, self) } } }
    open func setValue(_ value: Any?) { database_.write([(path, value)]) }
    open func setValue(_ value: Any?, withCompletionBlock block: @escaping (Error?, DatabaseReference) -> Void) { setValue(value); done(block) }
    @discardableResult open func setValue(_ value: Any?) async throws -> DatabaseReference { database_.write([(path, value)]); return self }
    open func setValue(_ value: Any?, andPriority priority: Any?) { setValue(value) }
    open func setValue(_ value: Any?, andPriority priority: Any?, withCompletionBlock block: @escaping (Error?, DatabaseReference) -> Void) { setValue(value); done(block) }
    open func removeValue() { database_.write([(path, nil)]) }
    open func removeValue(completionBlock block: @escaping (Error?, DatabaseReference) -> Void) { removeValue(); done(block) }
    @discardableResult open func removeValue() async throws -> DatabaseReference { database_.write([(path, nil)]); return self }
    open func updateChildValues(_ values: [AnyHashable: Any]) { database_.write(values.map { (path + Self.parts("\($0.key)"), $0.value) }) }
    open func updateChildValues(_ values: [AnyHashable: Any], withCompletionBlock block: @escaping (Error?, DatabaseReference) -> Void) { updateChildValues(values); done(block) }
    @discardableResult open func updateChildValues(_ values: [AnyHashable: Any]) async throws -> DatabaseReference { database_.write(values.map { (path + Self.parts("\($0.key)"), $0.value) }); return self }
    open func setPriority(_ priority: Any?) {}
    open func runTransactionBlock(_ block: @escaping (MutableData) -> TransactionResult) { runTransactionBlock(block) { _, _, _ in } }
    open func runTransactionBlock(_ block: @escaping (MutableData) -> TransactionResult, andCompletionBlock done: @escaping (Error?, Bool, DataSnapshot?) -> Void) {
        let data = MutableData(key, Tree.get(database_.tree.root, path[...])), result = block(data)
        if result.success { setValue((result.data ?? data).value) }
        let now = snapshot(); database_.callbackQueue.async { done(nil, result.success, now) }
    }
    // What is asked for when the app goes away: it never does while it runs.
    open func onDisconnectSetValue(_ value: Any?) {}
    open func onDisconnectRemoveValue() {}
    open func onDisconnectUpdateChildValues(_ values: [AnyHashable: Any]) {}
    open func cancelDisconnectOperations() {}
    open override var description: String { url }
}

open class DataSnapshot: NSObject, @unchecked Sendable {
    public let ref: DatabaseReference, value: Any?
    let order: Order
    init(_ r: DatabaseReference, _ v: Any?, _ o: Order = .priority) { ref = r; value = v; order = o }
    open var key: String { ref.key ?? "" }
    open var priority: Any? { nil }
    open func exists() -> Bool { value != nil && !(value is NSNull) }
    func sorted(_ by: Order) -> Any? { switch by { case .value: value; case .child(let path): Tree.get(value, path[...]); default: nil } }
    /// The children in the query's order.
    lazy var list: [DataSnapshot] = {
        let pairs: [(String, Any)] = (value as? [String: Any]).map { $0.map { ($0.key, $0.value) } } ?? (value as? [Any])?.enumerated().filter { !($0.element is NSNull) }.map { (String($0.offset), $0.element) } ?? []
        return pairs.map { DataSnapshot(ref.child($0.0), $0.1) }.sorted { a, b in
            let x = rank(a.sorted(order)), y = rank(b.sorted(order)); return x == y ? keyBefore(a.key, b.key) : x < y
        }
    }()
    open var childrenCount: UInt { UInt(list.count) }
    open var children: NSEnumerator { (list as NSArray).objectEnumerator() }
    open func hasChildren() -> Bool { !list.isEmpty }
    open func hasChild(_ path: String) -> Bool { childSnapshot(forPath: path).exists() }
    open func childSnapshot(forPath path: String) -> DataSnapshot { DataSnapshot(ref.child(path), Tree.get(value, DatabaseReference.parts(path)[...])) }
    open func valueInExportFormat() -> Any? { value }
    open func data<T: Decodable>(as type: T.Type) throws -> T {
        let json = try JSONSerialization.data(withJSONObject: ["v": value ?? NSNull()])
        return try JSONDecoder().decode([String: T].self, from: json)["v"]!
    }
}
extension DatabaseReference {
    public func setValue<T: Encodable>(from value: T, completion: ((Error?) -> Void)? = nil) throws {
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(["v": value])) as? [String: Any]
        setValue(json?["v"]); if let completion { database_.callbackQueue.async { completion(nil) } }
    }
}
open class MutableData: NSObject {
    public let key: String?
    open var value: Any?
    open var priority: Any?
    init(_ k: String?, _ v: Any?) { key = k; value = v }
    open var childrenCount: UInt { UInt((value as? [String: Any])?.count ?? (value as? [Any])?.count ?? 0) }
    open func hasChildren() -> Bool { childrenCount > 0 }
    open func childData(byAppendingPath path: String) -> MutableData { MutableData(DatabaseReference.parts(path).last, Tree.get(value, DatabaseReference.parts(path)[...])) }
}
open class TransactionResult: NSObject {
    let success: Bool, data: MutableData?
    init(_ s: Bool, _ d: MutableData?) { success = s; data = d }
    open class func success(withValue value: MutableData) -> TransactionResult { .init(true, value) }
    open class func abort() -> TransactionResult { .init(false, nil) }
}
open class ServerValue: NSObject {
    open class func timestamp() -> [AnyHashable: Any] { [".sv": "timestamp"] }
    open class func increment(_ delta: NSNumber) -> [AnyHashable: Any] { [".sv": ["increment": delta]] }
}
