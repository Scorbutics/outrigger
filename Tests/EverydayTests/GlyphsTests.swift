// Core Text's glyphs one by one, on the system's font: a glyph is its letter's own number.
import Foundation
import MotuCoreText
import XCTest

final class GlyphsTests: XCTestCase {
    func testALinesRunsSayWhichLettersTheyHold() throws {
        let string = NSMutableAttributedString(string: "ab", attributes: [NSAttributedString.Key("NSFont"): CTFontCreateWithName("A", 10, nil)])
        string.append(NSAttributedString(string: "cde", attributes: [NSAttributedString.Key("NSFont"): CTFontCreateWithName("B", 20, nil)]))
        let runs = try XCTUnwrap(CTLineGetGlyphRuns(CTLineCreateWithAttributedString(string)) as? [CTRun])
        XCTAssertEqual(runs.map { CTRunGetGlyphCount($0) }, [2, 3])
        var glyphs = [CGGlyph](repeating: 0, count: 3), indices = [Int](repeating: 0, count: 2), places = [CGPoint](repeating: .zero, count: 3)
        CTRunGetGlyphs(runs[1], .init(location: 0, length: 0), &glyphs)
        XCTAssertEqual(glyphs, Array("cde".utf16))
        CTRunGetStringIndices(runs[1], .init(location: 1, length: 2), &indices)
        XCTAssertEqual(indices, [3, 4])
        CTRunGetPositions(runs[1], .init(location: 0, length: 0), &places)
        XCTAssertTrue(places[0].x > 0 && places[1].x > places[0].x && places[2].x > places[1].x)
    }
    func testAdvancesAddUp() {
        let font = CTFontCreateWithName("A", 10, nil), glyphs = Array("ab".utf16); var each = [CGSize](repeating: .zero, count: 2)
        let all = CTFontGetAdvancesForGlyphs(font, .horizontal, glyphs, &each, 2)
        XCTAssertTrue(all > 0); XCTAssertEqual(all, Double(each[0].width + each[1].width), accuracy: 0.001)
    }
}
