// The pixels of images and of bitmap contexts, for apps that read or write them (a picture's main colour, a filter of
// their own, an image made from numbers). An image is a file here (BitmapFile): the renderer reads its pixels, and pixels
// become an image as a PNG.
import AppleAdditions
import typealias AppleAdditions.CFData
import CMotuInit
import Foundation
@_exported import OpenCoreGraphicsShims

extension CGBitmapInfo {
    var alpha: CGImageAlphaInfo { CGImageAlphaInfo(rawValue: rawValue & Self.alphaInfoMask.rawValue) ?? .none }
    var isLittle: Bool { [Self.byteOrder32Little.rawValue, Self.byteOrder16Little.rawValue].contains(rawValue & Self.byteOrderMask.rawValue) }
}

/// Memory of pixels of 8 bits a component: greys, alphas, or red, green and blue with or without an alpha, in the orders
/// Core Graphics has. Everything goes through red, green, blue, alpha, the others multiplied by it.
final class CGPixels: @unchecked Sendable {
    private(set) var memory: UnsafeMutableRawPointer?
    private var isOwn = false
    let width: Int, height: Int, bytesPerRow: Int, components: Int, info: CGBitmapInfo
    /// How many a pixel has.
    let bytes: Int

    init?(memory: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int? = nil, bytesPerRow: Int, components: Int, info: CGBitmapInfo) {
        let alpha = info.alpha
        guard bitsPerComponent == 8, components <= 1 || components == 3 else { return nil }
        bytes = bitsPerPixel.map { $0 / 8 } ?? (components == 3 ? 4 : components == 0 ? 1 : alpha == .none ? 1 : 2)
        guard bytes >= max(1, components), bytes <= 4 else { return nil }
        self.bytesPerRow = bytesPerRow > 0 ? bytesPerRow : width * bytes
        guard self.bytesPerRow >= width * bytes else { return nil }
        self.memory = memory; self.width = width; self.height = height; self.components = components; self.info = info
    }
    deinit { if isOwn { memory?.deallocate() } }

    func allocate() {
        guard memory == nil else { return }
        let made = UnsafeMutableRawPointer.allocate(byteCount: bytesPerRow * height, alignment: 16)
        made.initializeMemory(as: UInt8.self, repeating: 0, count: bytesPerRow * height)
        memory = made; isOwn = true
    }

    /// Where a pixel's red (or grey), green, blue and alpha are in its bytes.
    private var places: (red: Int, green: Int, blue: Int, alpha: Int?) {
        let first = [.premultipliedFirst, .first, .noneSkipFirst].contains(info.alpha), hasAlpha = [.premultipliedFirst, .first, .premultipliedLast, .last].contains(info.alpha)
        if components == 0 { return (0, 0, 0, 0) }
        if components == 1 { return bytes == 1 ? (0, 0, 0, nil) : first ? (1, 1, 1, hasAlpha ? 0 : nil) : (0, 0, 0, hasAlpha ? 1 : nil) }
        let from = first && bytes == 4 ? 1 : 0, alpha = bytes == 4 && hasAlpha ? (first ? 0 : 3) : nil
        // The least of 32 bits first: the other way round.
        return info.isLittle && bytes == 4 ? (3 - from, 2 - from, 1 - from, alpha.map { 3 - $0 }) : (from, from + 1, from + 2, alpha)
    }

    /// Whether nothing was written there.
    var isEmpty: Bool { memory.map { UnsafeRawBufferPointer(start: $0, count: bytesPerRow * height).allSatisfy { $0 == 0 } } ?? true }

    func read() -> [UInt8]? { memory.map { read(UnsafeRawBufferPointer(start: $0, count: bytesPerRow * height)) } }
    func read(_ from: UnsafeRawBufferPointer) -> [UInt8] {
        var out = [UInt8](repeating: 0, count: width * height * 4)
        let (r, g, b, a) = places, isMultiplied = ![.last, .first].contains(info.alpha), isAlpha = components == 0
        for y in 0..<height { for x in 0..<width {
            let i = y * bytesPerRow + x * bytes, o = (y * width + x) * 4
            guard i + bytes <= from.count else { return out }
            let alpha = a.map { from[i + $0] } ?? 255
            func value(_ v: UInt8) -> UInt8 { isMultiplied ? v : UInt8((Int(v) * Int(alpha) + 127) / 255) }
            if !isAlpha { out[o] = value(from[i + r]); out[o + 1] = value(from[i + g]); out[o + 2] = value(from[i + b]) }
            out[o + 3] = alpha
        } }
        return out
    }
    func write(_ rgba: [UInt8]) {
        guard let to = memory?.assumingMemoryBound(to: UInt8.self) else { return }
        let (r, g, b, a) = places
        for y in 0..<height { for x in 0..<width {
            let o = y * bytesPerRow + x * bytes, i = (y * width + x) * 4
            switch components {
            case 0: to[o] = rgba[i + 3]
            case 1:
                // How bright it looks, by the weights of Rec. 709.
                let red = Int(rgba[i]) * 2126, green = Int(rgba[i + 1]) * 7152, blue = Int(rgba[i + 2]) * 722
                to[o + r] = UInt8((red + green + blue + 5000) / 10000)
                if bytes == 2 { to[o + 1 - r] = a == nil ? 255 : rgba[i + 3] }
            default:
                to[o + r] = rgba[i]; to[o + g] = rgba[i + 1]; to[o + b] = rgba[i + 2]
                if bytes == 4 { to[o + (a ?? (6 - r - g - b))] = a == nil ? 255 : rgba[i + 3] }
            }
        } }
    }
    func image() -> CGImage? { read().flatMap { CGPicture.image(CGPicture.png($0, width: width, height: height)) } }
}

extension CGRecording {
    /// Paints what was drawn since into the memory, once there is one.
    func settle() {
        guard let pixels, pixels.memory != nil, groups.isEmpty, !drawings.isEmpty, let before = pixels.read() else { return }
        let new = drawings; drawings = []
        let all = CGRect(x: 0, y: 0, width: pixels.width, height: pixels.height), isEmpty = pixels.isEmpty
        // An image alone, over all of it: its own pixels.
        if isEmpty, new.count == 1, let one = new.first, case let .image(image, rect) = one.what, one.alpha == 1, one.clips.isEmpty, one.shadow == nil,
           one.transform.a == 1, one.transform.b == 0, one.transform.c == 0, one.transform.d == 1, rect.applying(one.transform) == all,
           let file = BitmapFile.of(image), let rgba = CGPicture.pixels?(file.name, pixels.width, pixels.height) {
            pixels.write(rgba); return
        }
        let under = isEmpty ? [] : CGPicture.image(CGPicture.png(before, width: pixels.width, height: pixels.height)).map { [CGDrawing(.image($0, all))] } ?? []
        guard let painted = CGPicture.image(under + new, size: all.size, scale: 1), let file = BitmapFile.of(painted), let rgba = CGPicture.pixels?(file.name, pixels.width, pixels.height) else { return }
        pixels.write(rgba)
    }
}

extension CGPicture {
    /// The renderer's: a file's pixels at a size, red, green, blue and alpha (the others multiplied by it), the top row first.
    nonisolated(unsafe) public static var pixels: ((_ file: String, _ width: Int, _ height: Int) -> [UInt8]?)?

    /// A PNG of pixels (red, green, blue and alpha, the others multiplied by it), not compressed.
    static func png(_ rgba: [UInt8], width: Int, height: Int) -> Data {
        var rows = [UInt8](); rows.reserveCapacity(height * (width * 4 + 1))
        for y in 0..<height {
            rows.append(0)
            for x in 0..<width {
                let i = (y * width + x) * 4, a = Int(rgba[i + 3])
                if a == 255 { rows.append(contentsOf: rgba[i..<i + 4]) }
                else if a == 0 { rows.append(contentsOf: [0, 0, 0, 0]) }
                else { for c in 0..<3 { rows.append(UInt8(min(255, (Int(rgba[i + c]) * 255 + a / 2) / a))) }; rows.append(UInt8(a)) }
            }
        }
        func big(_ v: Int) -> [UInt8] { [24, 16, 8, 0].map { UInt8(v >> $0 & 255) } }
        var out: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
        func chunk(_ name: String, _ body: [UInt8]) {
            let named = Array(name.utf8) + body
            var crc: UInt32 = .max; for b in named { crc = crcs[Int((crc ^ UInt32(b)) & 255)] ^ crc >> 8 }
            out += big(body.count) + named + big(Int(crc ^ .max))
        }
        chunk("IHDR", big(width) + big(height) + [8, 6, 0, 0, 0])
        // zlib's, its blocks stored as they are.
        var data: [UInt8] = [0x78, 0x01], at = 0; data.reserveCapacity(rows.count + rows.count / 65535 * 5 + 16)
        while at < rows.count {
            let n = min(65535, rows.count - at)
            data += [at + n == rows.count ? 1 : 0, UInt8(n & 255), UInt8(n >> 8), UInt8(~n & 255), UInt8(~n >> 8 & 255)] + rows[at..<at + n]; at += n
        }
        var a = 1, b = 0; for v in rows { a = (a + Int(v)) % 65521; b = (b + a) % 65521 }
        chunk("IDAT", data + big(b << 16 | a)); chunk("IEND", [])
        return Data(out)
    }
    private static let crcs: [UInt32] = (0..<256).map { n in (0..<8).reduce(UInt32(n)) { c, _ in c & 1 == 1 ? 0xEDB8_8320 ^ c >> 1 : c >> 1 } }
}

// An image made of pixels is one there is already: only a protocol's initializer can answer with another object than the one it starts.
public protocol _CGImageMade {}
extension CGImage: _CGImageMade {}
extension _CGImageMade {
    public init?(width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: CGBitmapInfo, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) {
        guard width > 0, height > 0, let data = provider.data as Data?,
              let pixels = CGPixels(memory: nil, width: width, height: height, bitsPerComponent: bitsPerComponent, bitsPerPixel: bitsPerPixel, bytesPerRow: bytesPerRow, components: space.numberOfComponents, info: bitmapInfo),
              let made = CGPicture.image(CGPicture.png(data.withUnsafeBytes { pixels.read($0) }, width: width, height: height)) as? Self else { return nil }
        self = made
    }
    public init?(jpegDataProviderSource provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) { self.init(file: provider) }
    public init?(pngDataProviderSource provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) { self.init(file: provider) }
    private init?(file provider: CGDataProvider) {
        guard let data = provider.data as Data?, BitmapFile.size(data) != nil, let made = CGPicture.image(data) as? Self else { return nil }
        self = made
    }
}
