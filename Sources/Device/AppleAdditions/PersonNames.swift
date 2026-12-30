// PersonNameComponentsFormatter, which Linux's Foundation declares and does not do: a name taken apart by its words, and
// put together in the order of its locale (family name first in Chinese, Japanese, Korean, Hungarian and Vietnamese).
import Foundation

open class PersonNameComponentsFormatter: Formatter {
    public enum Style: Int, Sendable { case `default` = 0, short, medium, long, abbreviated }
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let phonetic = Options(rawValue: 1 << 1)
    }

    open var style: Style = .default
    open var isPhonetic = false
    open var locale: Locale! = Locale.current

    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    open class func localizedString(from components: PersonNameComponents, style: Style, options: Options = []) -> String {
        let formatter = PersonNameComponentsFormatter()
        formatter.style = style
        return formatter.string(from: components)
    }

    private static let titles: Set<String> = ["mr", "mrs", "ms", "miss", "dr", "prof", "sir", "rev"]
    private static let endings: Set<String> = ["jr", "sr", "ii", "iii", "iv", "phd", "md", "esq"]

    open func personNameComponents(from string: String) -> PersonNameComponents? {
        func plain(_ word: String) -> String { word.lowercased().filter(\.isLetter) }
        var words = string.split(whereSeparator: \.isWhitespace).map(String.init), made = PersonNameComponents()
        guard !words.isEmpty else { return nil }
        if words.count > 1, Self.titles.contains(plain(words[0])) { made.namePrefix = words.removeFirst() }
        if words.count > 1, let last = words.last, Self.endings.contains(plain(last)) { made.nameSuffix = words.removeLast() }
        // "Family, Given".
        if words.count > 1, let at = words.firstIndex(where: { $0.hasSuffix(",") }), at < words.count - 1 {
            made.familyName = words[...at].joined(separator: " ").trimmingCharacters(in: CharacterSet(charactersIn: ","))
            made.givenName = words[(at + 1)...].joined(separator: " ")
            return made
        }
        made.givenName = words.removeFirst()
        made.familyName = words.popLast()
        if !words.isEmpty { made.middleName = words.joined(separator: " ") }
        return made
    }

    open func string(from components: PersonNameComponents) -> String {
        let c = components, words = [c.givenName, c.familyName].compactMap { $0 }.joined()
        let isEastern = words.unicodeScalars.contains { (0x3040 ... 0x30FF).contains($0.value) || (0x4E00 ... 0x9FFF).contains($0.value) || (0xAC00 ... 0xD7AF).contains($0.value) }
        let familyFirst = isEastern || ["hu", "vi"].contains((locale ?? .current).language.languageCode?.identifier ?? "")
        func said(_ parts: [String?]) -> String { parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: isEastern ? "" : " ") }
        switch style {
        case .short: return c.nickname ?? c.givenName ?? c.familyName ?? ""
        case .abbreviated:
            if isEastern { return c.familyName ?? c.givenName ?? "" }
            let letters = [c.givenName, c.familyName].compactMap { $0?.first.map { String($0).uppercased() } }
            return (familyFirst ? letters.reversed() : letters).joined()
        case .long: return said(familyFirst ? [c.namePrefix, c.familyName, c.middleName, c.givenName, c.nameSuffix] : [c.namePrefix, c.givenName, c.middleName, c.familyName, c.nameSuffix])
        case .default, .medium: return said(familyFirst ? [c.familyName, c.givenName] : [c.givenName, c.familyName])
        }
    }

    open override func string(for obj: Any?) -> String? { (obj as? PersonNameComponents).map(string(from:)) }
}
