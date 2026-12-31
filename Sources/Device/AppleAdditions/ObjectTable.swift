import Foundation

/// What is known of objects beside what they hold, by the object: gone when it is. An address alone does not say which
/// object is meant: the next one made may be where one that is gone was.
public struct _MotuObjectTable<Value> {
    private struct Entry { weak var owner: AnyObject?; var value: Value }
    private var entries: [ObjectIdentifier: Entry] = [:]
    private var sweepAt = 256

    public init() {}

    public subscript(object: AnyObject) -> Value? {
        get { entries[ObjectIdentifier(object)].flatMap { $0.owner === object ? $0.value : nil } }
        set {
            entries[ObjectIdentifier(object)] = newValue.map { Entry(owner: object, value: $0) }
            guard entries.count > sweepAt else { return }
            entries = entries.filter { $0.value.owner != nil }
            sweepAt = max(256, entries.count * 2)
        }
    }
}
