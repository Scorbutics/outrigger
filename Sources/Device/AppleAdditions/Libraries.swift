// What the libraries apps are built with name of iOS's system and no app did: each a small thing, done as documented.
import CoreFoundation
public import Foundation
#if canImport(FoundationNetworking)
public import FoundationNetworking
public import Dispatch
#endif

// MARK: - Text

public typealias UTF32Char = UInt32
public typealias UniChar = UInt16

public func NSSwapHostIntToLittle(_ x: UInt32) -> UInt32 { x.littleEndian }
public func NSSwapHostIntToBig(_ x: UInt32) -> UInt32 { x.bigEndian }
public func NSSwapLittleIntToHost(_ x: UInt32) -> UInt32 { UInt32(littleEndian: x) }
public func NSSwapBigIntToHost(_ x: UInt32) -> UInt32 { UInt32(bigEndian: x) }

extension StringProtocol where Index == String.Index {
    /// Word by word, or sentence by sentence, which Linux's Foundation does not: a word is letters, digits and what joins
    /// them (an apostrophe), a sentence goes to its full stop and the spaces after it. What comes to the body is the
    /// part, its place, and its place with what lies before the next.
    public func motuEnumerateSubstrings<R: RangeExpression>(in range: R, options: NSString.EnumerationOptions = [], sentences: Bool, _ body: (String?, Range<String.Index>, Range<String.Index>, inout Bool) -> Void) where R.Bound == String.Index {
        let within = range.relative(to: self); var parts: [Range<String.Index>] = [], at = within.lowerBound
        func letter(_ c: Character) -> Bool { c.isLetter || c.isNumber || c == "_" }
        while at < within.upperBound {
            let start = at
            if sentences {
                while at < within.upperBound, !".!?\n".contains(self[at]) { at = index(after: at) }
                while at < within.upperBound, ".!?\"')”’".contains(self[at]) { at = index(after: at) }
                while at < within.upperBound, self[at].isWhitespace { at = index(after: at) }
                parts.append(start..<at)
            } else if letter(self[at]) {
                while at < within.upperBound {
                    let next = index(after: at)
                    guard letter(self[at]) || ("'’.".contains(self[at]) && next < within.upperBound && letter(self[next])) else { break }
                    at = next
                }
                parts.append(start..<at)
            } else { at = index(after: at) }
        }
        var stop = false
        for i in options.contains(.reverse) ? Array(parts.indices.reversed()) : Array(parts.indices) {
            let before = i == 0 ? within.lowerBound : parts[i - 1].upperBound, after = i == parts.count - 1 ? within.upperBound : parts[i + 1].lowerBound
            body(options.contains(.substringNotRequired) ? nil : String(self[parts[i]]), parts[i], before..<after, &stop)
            if stop { return }
        }
    }
}

// MARK: - C's limits, which are expressions Swift does not read from Linux's headers

public let INT8_MIN: Int32 = -128, INT8_MAX: Int32 = 127, UINT8_MAX: Int32 = 255
public let INT16_MIN: Int32 = -32768, INT16_MAX: Int32 = 32767, UINT16_MAX: Int32 = 65535
public let INT32_MIN: Int32 = .min, UINT32_MAX: UInt32 = .max

// MARK: - Rectangles, by the functions' names

public let CGPointZero = CGPoint.zero, CGSizeZero = CGSize.zero, CGRectZero = CGRect.zero

public func CGRectGetMinX(_ rect: CGRect) -> CGFloat { rect.minX }
public func CGRectGetMidX(_ rect: CGRect) -> CGFloat { rect.midX }
public func CGRectGetMaxX(_ rect: CGRect) -> CGFloat { rect.maxX }
public func CGRectGetMinY(_ rect: CGRect) -> CGFloat { rect.minY }
public func CGRectGetMidY(_ rect: CGRect) -> CGFloat { rect.midY }
public func CGRectGetMaxY(_ rect: CGRect) -> CGFloat { rect.maxY }
public func CGRectGetWidth(_ rect: CGRect) -> CGFloat { rect.width }
public func CGRectGetHeight(_ rect: CGRect) -> CGFloat { rect.height }

// MARK: - Numbers

/// What Core Foundation says a number is kept as. (By its module's name: `import CoreFoundation` has one of its own number.)
@_disfavoredOverload public func CFNumberGetType(_ number: NSNumber) -> CFNumberType {
    switch UInt8(bitPattern: number.objCType.pointee) {
    case UInt8(ascii: "c"), UInt8(ascii: "B"): return .charType
    case UInt8(ascii: "C"), UInt8(ascii: "s"): return .sInt16Type
    case UInt8(ascii: "S"), UInt8(ascii: "i"): return .sInt32Type
    case UInt8(ascii: "f"): return .float32Type
    case UInt8(ascii: "d"): return .float64Type
    default: return .sInt64Type
    }
}

@_disfavoredOverload public func CFNumberIsFloatType(_ number: NSNumber) -> Bool { [.float32Type, .float64Type].contains(CFNumberGetType(number)) }

// MARK: - Errors, files

extension NSExceptionName {
    public static let internalInconsistencyException = NSExceptionName(rawValue: "NSInternalInconsistencyException")
    public static let invalidArgumentException = NSExceptionName(rawValue: "NSInvalidArgumentException")
}
extension Data.WritingOptions {
    public static var atomicWrite: Data.WritingOptions { .atomic }
}

// MARK: - The runtime's classes and the threads' policies

/// No class is found by an Objective-C name: there is no such runtime here.
public func objc_getClass(_ name: UnsafePointer<CChar>) -> Any! { nil }
@_silgen_name("$ss36_class_getInstancePositiveExtentSizeySiyXlXpF") private func instanceSize(_ type: AnyClass) -> Int
/// How much memory one of the class takes: its header and what it stores.
public func class_getInstanceSize(_ type: AnyClass?) -> Int { type.map { instanceSize($0) } ?? 0 }

#if !os(WASI)
public let PTHREAD_MUTEX_POLICY_FAIRSHARE_NP: Int32 = 1, PTHREAD_MUTEX_POLICY_FIRSTFIT_NP: Int32 = 3
/// Which thread is next is Linux's own choice.
@discardableResult public func pthread_mutexattr_setpolicy_np(_ attributes: UnsafeMutablePointer<pthread_mutexattr_t>, _ policy: Int32) -> Int32 { 0 }
/// What an optional says less of: Apple's headers do not say which pointers are never nil, and Linux's do.
@_disfavoredOverload public func pthread_key_create(_ key: UnsafeMutablePointer<pthread_key_t>, _ end: @escaping @convention(c) (UnsafeMutableRawPointer) -> Void) -> Int32 {
    Foundation.pthread_key_create(key, unsafeBitCast(end, to: (@convention(c) (UnsafeMutableRawPointer?) -> Void).self))
}
@_disfavoredOverload @discardableResult public func fwrite(_ bytes: UnsafeRawPointer!, _ size: Int, _ count: Int, _ file: UnsafeMutablePointer<FILE>?) -> Int { file.map { Foundation.fwrite(bytes, size, count, $0) } ?? 0 }
/// Nanoseconds, a tick each.
public struct mach_timebase_info: Sendable {
    public var numer: UInt32, denom: UInt32
    public init(numer: UInt32 = 0, denom: UInt32 = 0) { self.numer = numer; self.denom = denom }
    /// The call of the same name, which a C module can have beside the structure and Swift cannot.
    @discardableResult public init(_ info: UnsafeMutablePointer<mach_timebase_info>) { self.init(numer: 1, denom: 1); info.pointee = self }
}
public typealias mach_timebase_info_data_t = mach_timebase_info
public func mach_absolute_time() -> UInt64 { DispatchTime.now().uptimeNanoseconds }
#endif

// MARK: - The least TLS a session takes

#if canImport(FoundationNetworking)
/// Linux's Foundation has it, beside its sessions.
public typealias tls_protocol_version_t = FoundationNetworking.tls_protocol_version_t
#else
/// By the numbers the protocol itself writes (RFC 8446 and before).
public enum tls_protocol_version_t: UInt16, Sendable { case TLSv10 = 0x0301, TLSv11 = 0x0302, TLSv12 = 0x0303, TLSv13 = 0x0304, DTLSv10 = 0xFEFF, DTLSv12 = 0xFEFD }
#endif
/// Secure Transport's names for the versions, the older functions' own.
public typealias SSLCipherSuite = UInt16
public enum SSLProtocol: Int32, Sendable { case sslProtocolUnknown = 0, tlsProtocol1 = 4, tlsProtocol11 = 7, tlsProtocol12 = 8, dtlsProtocol1 = 9, tlsProtocol13 = 10, dtlsProtocol12 = 11 }

private enum TLSKey: Int { case least = 1, most, oldLeast, oldMost; var pointer: UnsafeRawPointer { UnsafeRawPointer(bitPattern: 0x7150 + rawValue)! } }
/// Kept as they are set. The connection is Linux's own libcurl's, whose least is TLS 1.2 as iOS's.
extension URLSessionConfiguration {
    public var tlsMinimumSupportedProtocolVersion: tls_protocol_version_t {
        get { objc_getAssociatedObject(self, TLSKey.least.pointer) as? tls_protocol_version_t ?? .TLSv12 }
        set { objc_setAssociatedObject(self, TLSKey.least.pointer, newValue, .OBJC_ASSOCIATION_RETAIN) }
    }
    public var tlsMaximumSupportedProtocolVersion: tls_protocol_version_t {
        get { objc_getAssociatedObject(self, TLSKey.most.pointer) as? tls_protocol_version_t ?? .TLSv13 }
        set { objc_setAssociatedObject(self, TLSKey.most.pointer, newValue, .OBJC_ASSOCIATION_RETAIN) }
    }
    public var tlsMinimumSupportedProtocol: SSLProtocol {
        get { objc_getAssociatedObject(self, TLSKey.oldLeast.pointer) as? SSLProtocol ?? .tlsProtocol12 }
        set { objc_setAssociatedObject(self, TLSKey.oldLeast.pointer, newValue, .OBJC_ASSOCIATION_RETAIN) }
    }
    public var tlsMaximumSupportedProtocol: SSLProtocol {
        get { objc_getAssociatedObject(self, TLSKey.oldMost.pointer) as? SSLProtocol ?? .tlsProtocol13 }
        set { objc_setAssociatedObject(self, TLSKey.oldMost.pointer, newValue, .OBJC_ASSOCIATION_RETAIN) }
    }
}
