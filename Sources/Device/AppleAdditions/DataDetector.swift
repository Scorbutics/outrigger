// What iOS's Foundation reads out of a text, and Linux's does not.
import Foundation

extension NSTextCheckingResult {
    /// What a detector finds in a match: a regular expression's has none, and no detector finds a date or an address here.
    public var date: Date? { nil }
    public var timeZone: TimeZone? { nil }
    public var duration: TimeInterval { 0 }
    public var url: URL? { (self as? Detected)?.link }
    public var phoneNumber: String? { (self as? Detected)?.number }
    public var addressComponents: [NSTextCheckingKey: String]? { nil }
}
public struct NSTextCheckingKey: Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue } }

public typealias NSTextCheckingTypes = UInt64
public let NSTextCheckingAllTypes: NSTextCheckingTypes = .max

private final class Detected: NSTextCheckingResult {
    let at: NSRange, link: URL?, number: String?
    init(_ at: NSRange, link: URL? = nil, number: String? = nil) { self.at = at; self.link = link; self.number = number; super.init() }
    required init?(coder: NSCoder) { nil }
    override var range: NSRange { at }
    override var numberOfRanges: Int { 1 }
    override func range(at index: Int) -> NSRange { at }
    override var resultType: CheckingType { link == nil ? .phoneNumber : .link }
}

/// Finds links (an address with its scheme, one that starts with `www.` or ends in a well-known domain, a mail's) and phone
/// numbers by their shape. Dates and postal addresses, which iOS finds too, are not looked for.
open class NSDataDetector: NSObject, @unchecked Sendable {
    public let checkingTypes: NSTextCheckingTypes
    public init(types checkingTypes: NSTextCheckingTypes) throws { self.checkingTypes = checkingTypes }

    private static let links = try! NSRegularExpression(pattern: #"\b[a-z][a-z0-9+.\-]*://[^\s<>"“”«»]+|\bmailto:[^\s<>"]+|\b[a-z0-9._%+\-]+@(?:[a-z0-9\-]+\.)+[a-z]{2,}\b|(?<![@\w.\-])(?:www\.(?:[a-z0-9\-]+\.)+[a-z]{2,}|(?:[a-z0-9\-]+\.)+(?:com|org|net|edu|gov|io|dev|app|co|me|info|ai|tv|us|uk|fr|de|es|it|eu|ca|au|jp|cn|ch|nl|be|se|br|in|ru))\b(?::\d+)?(?:[/?#][^\s<>"“”«»]*)?"#, options: .caseInsensitive)
    private static let numbers = try! NSRegularExpression(pattern: #"(?<![\w.+\-/])(?:\+\d{1,3}[ .\-]?)?(?:\(\d{2,4}\)[ .\-]?)?\d{2,4}(?:[ .\-]?\d{2,4}){1,4}(?![\w\-/])"#)

    open func matches(in string: String, options: NSRegularExpression.MatchingOptions = [], range: NSRange) -> [NSTextCheckingResult] {
        let text = string as NSString; var found: [Detected] = []
        func wants(_ type: NSTextCheckingResult.CheckingType) -> Bool { checkingTypes & UInt64(type.rawValue) != 0 }
        if wants(.link) {
            for m in Self.links.matches(in: string, range: range) {
                var at = m.range
                // A sentence's own punctuation after it, and a bracket it does not open, are not its.
                while at.length > 1, let last = text.substring(with: NSRange(location: at.location + at.length - 1, length: 1)).first {
                    let own = text.substring(with: at)
                    guard ".,;:!?'’*_".contains(last) || (last == ")" && own.filter { $0 == ")" }.count > own.filter { $0 == "(" }.count) || (last == "]" && !own.contains("[")) else { break }
                    at.length -= 1
                }
                let own = text.substring(with: at), scheme = own.contains("://") || own.lowercased().hasPrefix("mailto:")
                if let url = URL(string: scheme ? own : own.contains("@") && !own.contains("/") ? "mailto:\(own)" : "http://\(own)") { found.append(Detected(at, link: url)) }
            }
        }
        if wants(.phoneNumber) {
            for m in Self.numbers.matches(in: string, range: range) where !found.contains(where: { NSIntersectionRange($0.at, m.range).length > 0 }) {
                let own = text.substring(with: m.range), digits = own.filter(\.isNumber).count
                if (10...15).contains(digits) || (digits >= 7 && own.contains { "-+( ".contains($0) } && digits <= 15) { found.append(Detected(m.range, number: own)) }
            }
        }
        return found.sorted { $0.at.location < $1.at.location }
    }
    open func firstMatch(in string: String, options: NSRegularExpression.MatchingOptions = [], range: NSRange) -> NSTextCheckingResult? { matches(in: string, options: options, range: range).first }
    open func numberOfMatches(in string: String, options: NSRegularExpression.MatchingOptions = [], range: NSRange) -> Int { matches(in: string, options: options, range: range).count }
    open func rangeOfFirstMatch(in string: String, options: NSRegularExpression.MatchingOptions = [], range: NSRange) -> NSRange { firstMatch(in: string, options: options, range: range)?.range ?? NSRange(location: NSNotFound, length: 0) }
    open func enumerateMatches(in string: String, options: NSRegularExpression.MatchingOptions = [], range: NSRange, using block: (NSTextCheckingResult?, NSRegularExpression.MatchingFlags, UnsafeMutablePointer<ObjCBool>) -> Void) {
        var stop = ObjCBool(false)
        for m in matches(in: string, options: options, range: range) { block(m, [], &stop); if stop.boolValue { return } }
    }
}
