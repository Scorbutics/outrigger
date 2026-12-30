import AppleAdditions
import Foundation
import Testing

@Suite struct DetectorTests {
    private func found(_ text: String, _ type: NSTextCheckingResult.CheckingType) throws -> [String] {
        try NSDataDetector(types: type.rawValue).matches(in: text, range: NSRange(text.startIndex..., in: text)).map { $0.url?.absoluteString ?? $0.phoneNumber ?? "" }
    }
    @Test func linksAreFoundWithoutTheSentenceAroundThem() throws {
        #expect(try found("See https://a.org/b_(c)?d=1, (www.example.com) or 👍 example.io/x.", .link) == ["https://a.org/b_(c)?d=1", "http://www.example.com", "http://example.io/x"])
        #expect(try found("Mail ann@example.com. Not e.g. this, 3.14 or file.swift", .link) == ["mailto:ann@example.com"])
    }
    @Test func phoneNumbersAreFound() throws {
        #expect(try found("Call +1 (555) 010-9999 or 555-0100, room 12 in 2024", .phoneNumber) == ["+1 (555) 010-9999", "555-0100"])
    }
    @Test func aMatchHasItsTypeAndPlace() throws {
        let text = "👍 www.example.com"; var seen: [String] = []
        try NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue).enumerateMatches(in: text, range: NSRange(text.startIndex..., in: text)) { m, _, stop in
            if let m, m.resultType == .link, let r = Range(m.range, in: text) { seen.append(String(text[r])) }; stop.pointee = true
        }
        #expect(seen == ["www.example.com"])
    }
}
