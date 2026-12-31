// Sorting texts as the Files app lists them (Foundation's String.StandardComparator.localizedStandard
// and .localized), which Linux's Foundation keeps to Apple's systems: its own comparison options stop it.
import Foundation

/// Compares two texts in the person's language: `.localizedStandard` ignores case and reads numbers as numbers.
public struct LocalizedTextComparator: SortComparator, Hashable, Codable, Sendable {
    var standard: Bool
    public var order: SortOrder = .forward

    public func compare(_ lhs: String, _ rhs: String) -> ComparisonResult {
        let result = standard ? lhs.localizedStandardCompare(rhs) : lhs.localizedCompare(rhs)
        guard order == .reverse else { return result }
        return result == .orderedAscending ? .orderedDescending : result == .orderedDescending ? .orderedAscending : .orderedSame
    }
}

extension SortComparator where Self == LocalizedTextComparator {
    public static var localizedStandard: LocalizedTextComparator { LocalizedTextComparator(standard: true) }
    public static var localized: LocalizedTextComparator { LocalizedTextComparator(standard: false) }
}

/// A text that sorts by its language: what a descriptor made with such a comparator compares.
struct LocalizedText: Comparable {
    var text: String?
    var standard: Bool
    /// No text comes first.
    private func compared(_ other: Self) -> ComparisonResult {
        guard let text else { return other.text == nil ? .orderedSame : .orderedAscending }
        guard let second = other.text else { return .orderedDescending }
        return LocalizedTextComparator(standard: standard).compare(text, second)
    }
    static func == (a: Self, b: Self) -> Bool { a.compared(b) == .orderedSame }
    static func < (a: Self, b: Self) -> Bool { a.compared(b) == .orderedAscending }
}
extension String {
    var localizedStandardText: LocalizedText { LocalizedText(text: self, standard: true) }
    var localizedText: LocalizedText { LocalizedText(text: self, standard: false) }
}
extension Optional where Wrapped == String {
    var localizedStandardText: LocalizedText { LocalizedText(text: self, standard: true) }
    var localizedText: LocalizedText { LocalizedText(text: self, standard: false) }
}

extension SortDescriptor {
    public init(_ keyPath: KeyPath<Compared, String>, comparator: LocalizedTextComparator = .localizedStandard, order: SortOrder = .forward) {
        self.init(keyPath.appending(path: comparator.standard ? \.localizedStandardText : \.localizedText), order: order)
    }
    public init(_ keyPath: KeyPath<Compared, String?>, comparator: LocalizedTextComparator = .localizedStandard, order: SortOrder = .forward) {
        self.init(keyPath.appending(path: comparator.standard ? \.localizedStandardText : \.localizedText), order: order)
    }
}
