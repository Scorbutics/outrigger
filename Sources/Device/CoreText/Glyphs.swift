// Core Text's glyphs, one by one: how wide each is, and a line's runs of them. A glyph is drawn as the letter it
// stands for; one that stands for none (a mathematics font's larger brackets) is not drawn, and its box is its letters'.
import Foundation
@_exported import MotuCoreGraphics
import AppleAdditions
import typealias AppleAdditions.CFString
import typealias AppleAdditions.CFArray
import typealias AppleAdditions.CFDictionary

public enum CTFontOrientation: UInt32, Sendable { case `default` = 0, horizontal = 1, vertical = 2 }

extension CTFont {
    var file: FontFile? { FontFile.named(motuFace.name) }
    func string(_ glyph: CGGlyph) -> String? {
        let letter = file.map { $0.letter(UInt32(glyph)) } ?? UInt32(glyph)
        return letter.flatMap { $0 == 0 ? nil : Unicode.Scalar($0) }.map { String(Character($0)) }
    }
    /// The font file's own width; the system's font has no file here, so its letter is measured.
    func advance(_ glyph: CGGlyph) -> CGFloat {
        if let file, file.unitsPerEm > 0 { return CGFloat(file.advance(Int(glyph))) / CGFloat(file.unitsPerEm) * motuFace.size }
        return string(glyph).map { CTLine(NSAttributedString(string: $0, attributes: [NSAttributedString.Key("NSFont"): self])).size.width } ?? 0
    }
    /// The outline's box where the file gives it (TrueType's), else the letter's: from the baseline to a capital's height.
    func box(_ glyph: CGGlyph) -> CGRect {
        if let file, file.unitsPerEm > 0, let b = file.box(Int(glyph)) {
            let s = motuFace.size / CGFloat(file.unitsPerEm)
            return CGRect(x: CGFloat(b.0) * s, y: CGFloat(b.1) * s, width: CGFloat(b.2 - b.0) * s, height: CGFloat(b.3 - b.1) * s)
        }
        return CGRect(x: 0, y: 0, width: advance(glyph), height: metrics.capHeight)
    }
}

public func CTFontGetUnitsPerEm(_ font: CTFont) -> UInt32 { UInt32(font.file.map { $0.unitsPerEm } ?? 2048) }
public func CTFontGetUnderlineThickness(_ font: CTFont) -> CGFloat { font.motuFace.size * 0.05 }
public func CTFontGetUnderlinePosition(_ font: CTFont) -> CGFloat { font.motuFace.size * -0.1 }
/// A glyph's name is not read from the file: one letter's is the letter.
public func CTFontGetGlyphWithName(_ font: CTFont, _ name: CFString) -> CGGlyph {
    let name = Array("\(name)".utf16); var glyph: CGGlyph = 0
    if name.count == 1 { _ = CTFontGetGlyphsForCharacters(font, name, &glyph, 1) }
    return glyph
}
@discardableResult public func CTFontGetAdvancesForGlyphs(_ font: CTFont, _ orientation: CTFontOrientation, _ glyphs: UnsafePointer<CGGlyph>, _ advances: UnsafeMutablePointer<CGSize>?, _ count: CFIndex) -> Double {
    var all: CGFloat = 0
    for i in 0..<max(0, count) { let w = font.advance(glyphs[i]); advances?[i] = CGSize(width: w, height: 0); all += w }
    return Double(all)
}
/// Each glyph's box, and the one that holds them all, every one at the same start, as documented.
@discardableResult public func CTFontGetBoundingRectsForGlyphs(_ font: CTFont, _ orientation: CTFontOrientation, _ glyphs: UnsafePointer<CGGlyph>, _ rects: UnsafeMutablePointer<CGRect>?, _ count: CFIndex) -> CGRect {
    var all = CGRect.null
    for i in 0..<max(0, count) { let box = font.box(glyphs[i]); rects?[i] = box; all = all.union(box) }
    return all.isNull ? .zero : all
}
/// In the context's fill colour, each on its place, y going up as in CTLineDraw.
public func CTFontDrawGlyphs(_ font: CTFont, _ glyphs: UnsafePointer<CGGlyph>, _ positions: UnsafePointer<CGPoint>, _ count: Int, _ context: CGContext) {
    let start = context.textPosition, c = context.motuFill, color = CGColor(red: c[0], green: c[1], blue: c[2], alpha: c[3])
    for i in 0..<max(0, count) {
        guard let letter = font.string(glyphs[i]) else { continue }
        context.textPosition = positions[i]
        CTLineDraw(CTLine(NSAttributedString(string: letter, attributes: [NSAttributedString.Key("NSFont"): font, NSAttributedString.Key("CTForegroundColor"): color])), context)
    }
    context.textPosition = start
}

// MARK: - A line's runs

/// Letters next to each other with the same attributes. A glyph for each letter of the first plane.
public final class CTRun: NSObject, @unchecked Sendable {
    let string: NSAttributedString, range: NSRange, start: CGFloat
    init(_ string: NSAttributedString, _ range: NSRange, start: CGFloat) { self.string = string; self.range = range; self.start = start }
    var font: CTFont {
        let given = string.length == 0 ? nil : string.attribute(NSAttributedString.Key("NSFont"), at: 0, effectiveRange: nil)
        return given as? CTFont ?? (given as? any MotuFont).map { CTFont($0.motuFace) } ?? CTFont(MotuFontFace(name: nil, size: 12))
    }
    lazy var glyphs: [CGGlyph] = {
        let letters = Array(string.string.utf16); var all = [CGGlyph](repeating: 0, count: letters.count)
        _ = CTFontGetGlyphsForCharacters(font, letters, &all, letters.count); return all
    }()
    /// How far from the line's start each letter is.
    lazy var places: [CGFloat] = (0...range.length).map { $0 == 0 ? start : start + CTLine(part(string, CFRange(location: 0, length: $0))).size.width }
}
public func CTLineGetGlyphRuns(_ line: CTLine) -> CFArray {
    var runs: [CTRun] = []
    line.string.enumerateAttributes(in: NSRange(location: 0, length: line.string.length)) { _, range, _ in
        let before = range.location == 0 ? 0 : CTLine(part(line.string, CFRange(location: 0, length: range.location))).size.width
        runs.append(CTRun(line.string.attributedSubstring(from: range), range, start: before))
    }
    return NSArray(array: runs)
}
public func CTLineGetGlyphCount(_ line: CTLine) -> CFIndex { line.string.length }
public func CTRunGetGlyphCount(_ run: CTRun) -> CFIndex { run.range.length }
public func CTRunGetStringRange(_ run: CTRun) -> CFRange { CFRange(location: run.range.location, length: run.range.length) }
public func CTRunGetAttributes(_ run: CTRun) -> CFDictionary {
    let given = NSMutableDictionary()
    if run.string.length > 0 { for (k, v) in run.string.attributes(at: 0, effectiveRange: nil) { given[NSString(string: k.rawValue)] = v } }
    return given
}
/// The part asked for: a length of 0 is to the end, as documented.
private func each(_ run: CTRun, _ range: CFRange, _ body: (_ at: Int, _ index: Int) -> Void) {
    let end = range.length == 0 ? run.range.length : min(run.range.length, range.location + range.length)
    for i in max(0, range.location)..<max(max(0, range.location), end) { body(i - max(0, range.location), i) }
}
public func CTRunGetGlyphs(_ run: CTRun, _ range: CFRange, _ buffer: UnsafeMutablePointer<CGGlyph>) { each(run, range) { buffer[$0] = run.glyphs[$1] } }
public func CTRunGetPositions(_ run: CTRun, _ range: CFRange, _ buffer: UnsafeMutablePointer<CGPoint>) { each(run, range) { buffer[$0] = CGPoint(x: run.places[$1], y: 0) } }
public func CTRunGetAdvances(_ run: CTRun, _ range: CFRange, _ buffer: UnsafeMutablePointer<CGSize>) { each(run, range) { buffer[$0] = CGSize(width: run.places[$1 + 1] - run.places[$1], height: 0) } }
public func CTRunGetStringIndices(_ run: CTRun, _ range: CFRange, _ buffer: UnsafeMutablePointer<CFIndex>) { each(run, range) { buffer[$0] = run.range.location + $1 } }
/// Asked for one by one instead: a caller has to be ready for none, as documented.
public func CTRunGetStringIndicesPtr(_ run: CTRun) -> UnsafePointer<CFIndex>? { nil }
public func CTRunGetGlyphsPtr(_ run: CTRun) -> UnsafePointer<CGGlyph>? { nil }
public func CTRunGetPositionsPtr(_ run: CTRun) -> UnsafePointer<CGPoint>? { nil }
public func CTRunGetAdvancesPtr(_ run: CTRun) -> UnsafePointer<CGSize>? { nil }
@discardableResult public func CTRunGetTypographicBounds(_ run: CTRun, _ range: CFRange, _ ascent: UnsafeMutablePointer<CGFloat>?, _ descent: UnsafeMutablePointer<CGFloat>?, _ leading: UnsafeMutablePointer<CGFloat>?) -> Double {
    ascent?.pointee = run.font.metrics.ascent; descent?.pointee = run.font.metrics.descent; leading?.pointee = run.font.metrics.leading
    let from = min(max(0, range.location), run.range.length), to = range.length == 0 ? run.range.length : min(run.range.length, from + range.length)
    return Double(run.places[to] - run.places[from])
}
