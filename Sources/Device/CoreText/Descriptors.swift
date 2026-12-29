// What a font's file says of itself (OpenType's own tables, a public format): its names, its style, how many glyphs it
// has and which letters. Core Text's descriptors and attributes are read from it.
import Foundation
@_exported import MotuCoreGraphics
import AppleAdditions
import typealias AppleAdditions.CFString
import typealias AppleAdditions.CFDictionary
import typealias AppleAdditions.CFURL
import typealias AppleAdditions.CFArray
import typealias AppleAdditions.CFTypeRef

struct FontFile {
    let url: URL
    var family = "", style = "", full = "", postScript = ""
    var glyphs = 0, weight = 400, bold = false, italic = false, monospaced = false
    private var letters: [ClosedRange<UInt32>: (UInt32) -> UInt32] = [:]
    private(set) var unitsPerEm = 0
    private var widths = (table: 0, count: 0), outlines: (glyf: Int, loca: Int, long: Bool)?, bytes = Bytes(b: [])
    nonisolated(unsafe) private static var files: (list: String, fonts: [FontFile])?
    private static let lock = NSLock()

    /// Every font of a file: a collection has several.
    static func read(_ url: URL) -> [FontFile] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        let bytes = Bytes(b: [UInt8](data))
        guard bytes.tag(0) == "ttcf" else { return FontFile(url, bytes, at: 0).map { [$0] } ?? [] }
        return (0..<min(bytes.u32(8), 64)).compactMap { FontFile(url, bytes, at: Int(bytes.u32(12 + 4 * Int($0)))) }
    }
    /// The app's font of that name, by its PostScript, full or family name.
    /// (The files are read once: glyphs are asked for one by one.)
    static func named(_ name: String?) -> FontFile? {
        guard let name else { return nil }
        let list = getenv("OPENSWIFTUI_FONTS").map { String(cString: $0) } ?? ""
        lock.lock(); defer { lock.unlock() }
        if files?.list != list { files = (list, list.split(separator: ":").flatMap { read(URL(fileURLWithPath: String($0))) }) }
        let all = files?.fonts ?? []
        return all.first { $0.postScript == name || $0.full == name } ?? all.first { $0.family == name }
    }

    /// Reads past the end are zeros.
    struct Bytes {
        let b: [UInt8]
        func u8(_ i: Int) -> Int { i >= 0 && i < b.count ? Int(b[i]) : 0 }
        func u16(_ i: Int) -> Int { u8(i) << 8 | u8(i + 1) }
        func u32(_ i: Int) -> UInt32 { UInt32(u16(i)) << 16 | UInt32(u16(i + 2)) }
        func tag(_ i: Int) -> String { String(decoding: (i..<i + 4).map { UInt8(u8($0)) }, as: UTF8.self) }
    }

    private init?(_ url: URL, _ f: Bytes, at start: Int) {
        guard f.u32(start) == 0x0001_0000 || ["OTTO", "true"].contains(f.tag(start)) else { return nil }
        self.url = url
        var tables: [String: Int] = [:]
        for i in 0..<f.u16(start + 4) { let r = start + 12 + 16 * i; tables[f.tag(r)] = Int(f.u32(r + 8)) }
        guard let maxp = tables["maxp"], let name = tables["name"] else { return nil }
        glyphs = f.u16(maxp + 4)
        bytes = f
        if let head = tables["head"] {
            unitsPerEm = f.u16(head + 18)
            if let glyf = tables["glyf"], let loca = tables["loca"] { outlines = (glyf, loca, f.u16(head + 50) != 0) }
        }
        if let hhea = tables["hhea"], let hmtx = tables["hmtx"] { widths = (hmtx, f.u16(hhea + 34)) }
        var names: [Int: String] = [:]
        for i in 0..<f.u16(name + 2) {
            let r = name + 6 + 12 * i, at = name + f.u16(name + 4) + f.u16(r + 10), id = f.u16(r + 6), wide = f.u16(r) != 1
            guard id < 18, names[id] == nil || (wide && f.u16(r + 4) == 0x409) else { continue }
            let raw = (0..<f.u16(r + 8)).map { UInt8(f.u8(at + $0)) }
            names[id] = wide ? String(decoding: stride(from: 0, to: raw.count - 1, by: 2).map { UInt16(raw[$0]) << 8 | UInt16(raw[$0 + 1]) }, as: UTF16.self) : String(decoding: raw, as: UTF8.self)
        }
        family = names[16] ?? names[1] ?? ""; style = names[17] ?? names[2] ?? "Regular"; full = names[4] ?? family; postScript = names[6] ?? full
        if let head = tables["head"] { bold = f.u16(head + 44) & 1 != 0; italic = f.u16(head + 44) & 2 != 0 }
        if let os2 = tables["OS/2"] { weight = f.u16(os2 + 4); bold = bold || f.u16(os2 + 62) & 0x20 != 0; italic = italic || f.u16(os2 + 62) & 1 != 0 }
        if let post = tables["post"] { monospaced = f.u32(post + 12) != 0 }
        guard let cmap = tables["cmap"] else { return }
        let maps = (0..<f.u16(cmap + 2)).map { cmap + Int(f.u32(cmap + 8 + 8 * $0)) }
        if let m = maps.first(where: { f.u16($0) == 12 }) {
            for i in 0..<min(Int(f.u32(m + 12)), 65536) {
                let g = m + 16 + 12 * i, a = f.u32(g), z = f.u32(g + 4), first = f.u32(g + 8)
                if a <= z { letters[a...z] = { first &+ ($0 - a) } }
            }
        } else if let m = maps.first(where: { f.u16($0) == 4 }) {
            let n = f.u16(m + 6)
            for i in 0..<n / 2 {
                let z = f.u16(m + 14 + 2 * i), a = f.u16(m + 16 + n + 2 * i), delta = f.u16(m + 16 + 2 * n + 2 * i), slot = m + 16 + 3 * n + 2 * i, offset = f.u16(slot)
                guard a <= z, a != 0xFFFF else { continue }
                letters[UInt32(a)...UInt32(z)] = { c in
                    if offset == 0 { return UInt32((Int(c) + delta) & 0xFFFF) }
                    let g = f.u16(slot + offset + 2 * (Int(c) - a)); return g == 0 ? 0 : UInt32((g + delta) & 0xFFFF)
                }
            }
        }
    }
    func glyph(_ letter: UInt32) -> UInt32 { letters.first { $0.key.contains(letter) }?.value(letter) ?? 0 }
    /// The first letter a glyph stands for.
    func letter(_ glyph: UInt32) -> UInt32? {
        Self.lock.lock(); defer { Self.lock.unlock() }
        if stands.letters == nil {
            var all: [UInt32: UInt32] = [:]
            for (range, of) in letters.sorted(by: { $0.key.lowerBound < $1.key.lowerBound }) { for l in range.prefix(65536) where all[of(l)] == nil { all[of(l)] = l } }
            stands.letters = all
        }
        return stands.letters?[glyph]
    }
    private final class Letters { var letters: [UInt32: UInt32]? }
    private let stands = Letters()
    /// The glyphs past the last width have the last one.
    func advance(_ glyph: Int) -> Int { widths.count == 0 ? 0 : bytes.u16(widths.table + 4 * min(glyph, widths.count - 1)) }
    /// Left, bottom, right, top of a TrueType outline; an empty one's are zeros.
    func box(_ glyph: Int) -> (Int, Int, Int, Int)? {
        guard let o = outlines, glyph < glyphs else { return nil }
        func offset(_ i: Int) -> Int { o.long ? Int(bytes.u32(o.loca + 4 * i)) : 2 * bytes.u16(o.loca + 2 * i) }
        let at = offset(glyph); guard offset(glyph + 1) > at else { return (0, 0, 0, 0) }
        func signed(_ i: Int) -> Int { Int(Int16(truncatingIfNeeded: bytes.u16(o.glyf + at + i))) }
        return (signed(2), signed(4), signed(6), signed(8))
    }
    var traits: CTFontSymbolicTraits { [bold ? .traitBold : [], italic ? .traitItalic : [], monospaced ? .traitMonoSpace : []] }
}

public struct CTFontSymbolicTraits: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let traitItalic = Self(rawValue: 1), traitBold = Self(rawValue: 2), traitExpanded = Self(rawValue: 32), traitCondensed = Self(rawValue: 64), traitMonoSpace = Self(rawValue: 1024)
    public static let traitVertical = Self(rawValue: 2048), traitUIOptimized = Self(rawValue: 4096), traitColorGlyphs = Self(rawValue: 8192), traitComposite = Self(rawValue: 16384)
    public static let italicTrait = traitItalic, boldTrait = traitBold, monoSpaceTrait = traitMonoSpace
}

private func key(_ s: String) -> CFString { NSString(string: s) }
public let kCTFontURLAttribute = key("NSCTFontFileURLAttribute"), kCTFontNameAttribute = key("NSFontNameAttribute"), kCTFontDisplayNameAttribute = key("NSFontVisibleNameAttribute")
public let kCTFontFamilyNameAttribute = key("NSFontFamilyAttribute"), kCTFontStyleNameAttribute = key("NSFontFaceAttribute"), kCTFontTraitsAttribute = key("NSCTFontTraitsAttribute")
public let kCTFontVariationAttribute = key("NSCTFontVariationAttribute"), kCTFontSizeAttribute = key("NSFontSizeAttribute"), kCTFontFeatureSettingsAttribute = key("NSCTFontFeatureSettingsAttribute")
public let kCTFontSymbolicTrait = key("NSCTFontSymbolicTrait"), kCTFontWeightTrait = key("NSCTFontWeightTrait"), kCTFontWidthTrait = key("NSCTFontProportionTrait"), kCTFontSlantTrait = key("NSCTFontSlantTrait")
public let kCTFontManagerErrorFontURLsKey = key("CTFontManagerErrorFontURLs"), kCTFontManagerRegisteredFontsChangedNotification = key("CTFontManagerFontChangedNotification")

public func CTFontManagerCreateFontDescriptorsFromURL(_ url: CFURL) -> CFArray? {
    let fonts = FontFile.read(url as URL); return fonts.isEmpty ? nil : NSArray(array: fonts.map { CTFontDescriptor(name: $0.postScript, size: 0, file: $0) })
}
public func CTFontDescriptorCreateWithAttributes(_ attributes: CFDictionary) -> CTFontDescriptor {
    var given: [String: Any] = [:]; for (k, v) in attributes { given["\(k)"] = v }
    let name = given["\(kCTFontNameAttribute)"] ?? given["\(kCTFontFamilyNameAttribute)"]
    return CTFontDescriptor(name: name.map { "\($0)" }, size: (given["\(kCTFontSizeAttribute)"] as? NSNumber).map { CGFloat($0.doubleValue) } ?? 0, given: given)
}
private func attribute(_ name: CFString, _ size: CGFloat, _ font: String?, _ file: FontFile?, _ traits: CTFontSymbolicTraits) -> CFTypeRef? {
    let name = name as NSString
    func text(_ s: String?) -> CFTypeRef? { s.map { NSString(string: $0) } }
    switch name {
    case kCTFontURLAttribute: return file.map { $0.url as NSURL }
    case kCTFontNameAttribute: return text(file?.postScript ?? font)
    case kCTFontDisplayNameAttribute: return text(file?.full ?? font)
    case kCTFontFamilyNameAttribute: return text(file?.family ?? font?.split(separator: "-").first.map(String.init))
    case kCTFontStyleNameAttribute: return text(file?.style ?? "Regular")
    case kCTFontSizeAttribute: return NSNumber(value: Double(size))
    case kCTFontTraitsAttribute: return NSDictionary(dictionary: [kCTFontSymbolicTrait: NSNumber(value: traits.rawValue)])
    default: return nil
    }
}
public func CTFontDescriptorCopyAttribute(_ descriptor: CTFontDescriptor, _ name: CFString) -> CFTypeRef? {
    if let given = descriptor.given["\(name)"] { return given as? CFTypeRef ?? NSString(string: "\(given)") }
    let file = descriptor.file ?? FontFile.named(descriptor.name)
    return attribute(name, descriptor.size, descriptor.name, file, file?.traits ?? [])
}
public func CTFontCopyAttribute(_ font: CTFont, _ name: CFString) -> CFTypeRef? { attribute(name, font.motuFace.size, "\(CTFontCopyPostScriptName(font))", FontFile.named(font.motuFace.name), CTFontGetSymbolicTraits(font)) }
public func CTFontCopyFontDescriptor(_ font: CTFont) -> CTFontDescriptor { CTFontDescriptor(name: font.motuFace.name, size: font.motuFace.size, file: FontFile.named(font.motuFace.name)) }
public func CTFontGetSymbolicTraits(_ font: CTFont) -> CTFontSymbolicTraits {
    let face = font.motuFace
    return (FontFile.named(face.name)?.traits ?? []).union([face.weight >= 6 ? .traitBold : [], face.italic ? .traitItalic : [], face.monospaced ? .traitMonoSpace : []])
}
/// The font bold, slanted or of one width, where the mask says so.
public func CTFontCreateCopyWithSymbolicTraits(_ font: CTFont, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ value: CTFontSymbolicTraits, _ mask: CTFontSymbolicTraits) -> CTFont? {
    var face = font.motuFace; if size != 0 { face.size = size }
    if mask.contains(.traitBold) { face.weight = value.contains(.traitBold) ? max(face.weight, 7) : min(face.weight, 4) }
    if mask.contains(.traitItalic) { face.italic = value.contains(.traitItalic) }
    if mask.contains(.traitMonoSpace) { face.monospaced = value.contains(.traitMonoSpace) }
    return CTFont(face)
}
public func CTFontGetGlyphCount(_ font: CTFont) -> CFIndex { FontFile.named(font.motuFace.name)?.glyphs ?? 0 }
/// A letter outside the first plane has its glyph at its first half, as documented. The system's font has no file here:
/// its glyphs are the letters' own numbers.
public func CTFontGetGlyphsForCharacters(_ font: CTFont, _ characters: UnsafePointer<UniChar>, _ glyphs: UnsafeMutablePointer<CGGlyph>, _ count: CFIndex) -> Bool {
    let file = FontFile.named(font.motuFace.name); var all = true, i = 0
    while i < count {
        var letter = UInt32(characters[i]), step = 1
        if (0xD800..<0xDC00).contains(letter), i + 1 < count { letter = 0x10000 + (letter - 0xD800) << 10 + (UInt32(characters[i + 1]) &- 0xDC00); step = 2; glyphs[i + 1] = 0 }
        let glyph = file.map { $0.glyph(letter) } ?? (letter <= 0xFFFF ? letter : 0)
        glyphs[i] = CGGlyph(truncatingIfNeeded: glyph); if glyph == 0 { all = false }
        i += step
    }
    return all
}
