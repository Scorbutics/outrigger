// Foundation's and Darwin's names that Linux's have not, which packages and apps write beside the ordinary ones.
public import CoreFoundation
#if canImport(Dispatch)
public import Dispatch
#endif
public import Foundation
#if canImport(FoundationNetworking)
public import FoundationNetworking
#endif

/// A framework's error, which is an NSError on iOS (`SKError.paymentCancelled`): of its domain, with its code.
public protocol NSErrorBridged: CustomNSError {}
extension NSErrorBridged {
    public var userInfo: [String: Any] { errorUserInfo }
    public var _nsError: NSError { self as NSError }
}
extension NSError { public typealias UserInfoKey = String }

extension ProcessInfo {
    /// The app is never suspended here: the work is done, off the main thread, and never expires.
    public func performExpiringActivity(withReason reason: String, using block: @escaping @Sendable (Bool) -> Void) {
        #if canImport(Dispatch)
        DispatchQueue.global().async { block(false) }
        #else
        block(false)
        #endif
    }
}

extension UndoManager {
    public var undoMenuItemTitle: String { undoMenuTitle(forUndoActionName: undoActionName) }
    public var redoMenuItemTitle: String { redoMenuTitle(forUndoActionName: redoActionName) }
    public func undoMenuTitle(forUndoActionName actionName: String) -> String { actionName.isEmpty ? "Undo" : "Undo \(actionName)" }
    public func redoMenuTitle(forUndoActionName actionName: String) -> String { actionName.isEmpty ? "Redo" : "Redo \(actionName)" }
}

#if canImport(Dispatch)
extension DispatchTime {
    public func distance(to other: DispatchTime) -> DispatchTimeInterval { .nanoseconds(Int(Int64(bitPattern: other.uptimeNanoseconds &- uptimeNanoseconds))) }
    public func advanced(by n: DispatchTimeInterval) -> DispatchTime { self + n }
}
#endif

extension HTTPURLResponse {
    /// URLResponse's own initializer, which HTTPURLResponse inherits on iOS: a response of status 200, with these headers.
    public static func _plain(url: URL, mimeType: String?, expectedContentLength length: Int, textEncodingName name: String?) -> HTTPURLResponse {
        var fields = ["Content-Length": "\(length)"]; if let mimeType { fields["Content-Type"] = mimeType + (name.map { "; charset=\($0)" } ?? "") }
        return HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: fields)!
    }
}

// MARK: - A file's bytes and lines

extension FileHandle {
    /// What is in the file from where it is read, a byte at a time.
    public struct AsyncBytes: AsyncSequence, Sendable {
        public typealias Element = UInt8
        let handle: FileHandle
        public struct AsyncIterator: AsyncIteratorProtocol {
            let handle: FileHandle
            var held: [UInt8] = [], at = 0
            public mutating func next() async throws -> UInt8? {
                if at == held.count { held = [UInt8](try handle.read(upToCount: 1 << 14) ?? Data()); at = 0 }
                guard at < held.count else { return nil }
                at += 1; return held[at - 1]
            }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(handle: handle) }
    }
    public var bytes: AsyncBytes { AsyncBytes(handle: self) }
}
/// Bytes as the lines of a text: ended by a line feed, a carriage return or both; an empty one is left out, as Foundation does.
public struct AsyncLineSequence<Base: AsyncSequence>: AsyncSequence where Base.Element == UInt8 {
    public typealias Element = String
    let base: Base
    public struct AsyncIterator: AsyncIteratorProtocol {
        var bytes: Base.AsyncIterator
        public mutating func next() async throws -> String? {
            var line: [UInt8] = []
            while let byte = try await bytes.next() {
                if byte == 0x0A || byte == 0x0D { if line.isEmpty { continue }; return String(decoding: line, as: UTF8.self) }
                line.append(byte)
            }
            return line.isEmpty ? nil : String(decoding: line, as: UTF8.self)
        }
    }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(bytes: base.makeAsyncIterator()) }
}
extension AsyncLineSequence: Sendable where Base: Sendable {}
extension URL {
    /// What is at the address, whole before its first byte: a file's, or what a server answers.
    public struct AsyncBytes: AsyncSequence, Sendable {
        public typealias Element = UInt8
        let url: URL
        public struct AsyncIterator: AsyncIteratorProtocol {
            let url: URL
            var held: Data.Iterator?
            public mutating func next() async throws -> UInt8? {
                if held == nil { held = try await Self.read(url).makeIterator() }
                return held?.next()
            }
            private static func read(_ url: URL) async throws -> Data {
                #if canImport(FoundationNetworking)
                if !url.isFileURL { return try await URLSession.shared.data(from: url).0 }
                #endif
                return try Data(contentsOf: url)
            }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(url: url) }
    }
    public var resourceBytes: AsyncBytes { AsyncBytes(url: self) }
    public var lines: AsyncLineSequence<AsyncBytes> { resourceBytes.lines }
}
extension AsyncSequence where Element == UInt8 { public var lines: AsyncLineSequence<Self> { AsyncLineSequence(base: self) } }

// MARK: - Darwin

#if !os(WASI)
public let CTL_KERN: Int32 = 1, CTL_VM: Int32 = 2, CTL_NET: Int32 = 4, CTL_HW: Int32 = 6
public let KERN_OSTYPE: Int32 = 1, KERN_OSRELEASE: Int32 = 2, KERN_VERSION: Int32 = 4, KERN_PROC: Int32 = 14, KERN_BOOTTIME: Int32 = 21, KERN_OSVERSION: Int32 = 65
public let KERN_PROC_ALL: Int32 = 0, KERN_PROC_PID: Int32 = 1, HW_MACHINE: Int32 = 1, HW_MODEL: Int32 = 2, HW_NCPU: Int32 = 3, HW_MEMSIZE: Int32 = 24
/// Set for a process with a debugger, which this one never says it has.
public let P_TRACED: Int32 = 0x0000_0800
/// (A union on iOS: when the process started.)
public struct extern_proc_p_un { public var __p_starttime = timeval(); public init() {} }
public struct extern_proc { public var p_flag: Int32 = 0, p_pid: pid_t = 0, p_un = extern_proc_p_un(); public var p_starttime: timeval { get { p_un.__p_starttime } set { p_un.__p_starttime = newValue } }; public init() {} }
public struct kinfo_proc { public var kp_proc = extern_proc(); public init() {} }
/// The machine is a simulator's (`arm64`), when it was started is what the system says; the rest is nought.
@discardableResult public func sysctl(_ name: UnsafeMutablePointer<Int32>!, _ count: UInt32, _ old: UnsafeMutableRawPointer!, _ oldSize: UnsafeMutablePointer<Int>!, _ new: UnsafeMutableRawPointer!, _ newSize: Int) -> Int32 {
    func give(_ text: String) {
        let bytes = Array(text.utf8CString), room = oldSize?.pointee ?? 0
        if let old { bytes.prefix(room).withUnsafeBytes { old.copyMemory(from: $0.baseAddress!, byteCount: $0.count) } }
        oldSize?.pointee = old == nil ? bytes.count : min(room, bytes.count)
    }
    switch (name[0], count > 1 ? name[1] : 0) {
    case (CTL_HW, HW_MACHINE), (CTL_HW, HW_MODEL): give("arm64")
    case (CTL_KERN, KERN_OSTYPE): give("Darwin")
    case (CTL_KERN, KERN_BOOTTIME):
        if let old, let room = oldSize?.pointee, room >= MemoryLayout<timeval>.size {
            var up = timespec(); clock_gettime(CLOCK_MONOTONIC, &up)
            old.storeBytes(of: timeval(tv_sec: time(nil) - up.tv_sec, tv_usec: 0), as: timeval.self)
        }
        oldSize?.pointee = MemoryLayout<timeval>.size
    case (CTL_HW, HW_NCPU): old?.storeBytes(of: Int32(ProcessInfo.processInfo.processorCount), as: Int32.self); oldSize?.pointee = 4
    default: if let old, let room = oldSize?.pointee { memset(old, 0, room) }
    }
    return 0
}
public struct Dl_info { public var dli_fname: UnsafePointer<CChar>!, dli_fbase: UnsafeMutableRawPointer!, dli_sname: UnsafePointer<CChar>!, dli_saddr: UnsafeMutableRawPointer!; public init() {} }
@_silgen_name("dladdr") public func dladdr(_ address: UnsafeRawPointer!, _ info: UnsafeMutablePointer<Dl_info>!) -> Int32
#endif

@_disfavoredOverload public func CFSwapInt16HostToBig(_ x: UInt16) -> UInt16 { x.bigEndian }
@_disfavoredOverload public func CFSwapInt32HostToBig(_ x: UInt32) -> UInt32 { x.bigEndian }
@_disfavoredOverload public func CFSwapInt64HostToBig(_ x: UInt64) -> UInt64 { x.bigEndian }
@_disfavoredOverload public func CFSwapInt16BigToHost(_ x: UInt16) -> UInt16 { UInt16(bigEndian: x) }
@_disfavoredOverload public func CFSwapInt32BigToHost(_ x: UInt32) -> UInt32 { UInt32(bigEndian: x) }
@_disfavoredOverload public func CFSwapInt64BigToHost(_ x: UInt64) -> UInt64 { UInt64(bigEndian: x) }

private let atoms = NSLock()
private func add<T: FixedWidthInteger>(_ n: T, _ to: UnsafeMutablePointer<T>!) -> T { atoms.lock(); defer { atoms.unlock() }; to.pointee &+= n; return to.pointee }
@discardableResult public func OSAtomicIncrement32(_ value: UnsafeMutablePointer<Int32>!) -> Int32 { add(1, value) }
@discardableResult public func OSAtomicDecrement32(_ value: UnsafeMutablePointer<Int32>!) -> Int32 { add(-1, value) }
@discardableResult public func OSAtomicIncrement64(_ value: UnsafeMutablePointer<Int64>!) -> Int64 { add(1, value) }
@discardableResult public func OSAtomicDecrement64(_ value: UnsafeMutablePointer<Int64>!) -> Int64 { add(-1, value) }
@discardableResult public func OSAtomicAdd32(_ n: Int32, _ value: UnsafeMutablePointer<Int32>!) -> Int32 { add(n, value) }
@discardableResult public func OSAtomicAdd64(_ n: Int64, _ value: UnsafeMutablePointer<Int64>!) -> Int64 { add(n, value) }

private func swap<T: FixedWidthInteger>(_ old: T, _ new: T, _ at: UnsafeMutablePointer<T>!) -> Bool { atoms.withLock { guard at.pointee == old else { return false }; at.pointee = new; return true } }
public func OSAtomicCompareAndSwap32(_ old: Int32, _ new: Int32, _ value: UnsafeMutablePointer<Int32>!) -> Bool { swap(old, new, value) }
public func OSAtomicCompareAndSwap32Barrier(_ old: Int32, _ new: Int32, _ value: UnsafeMutablePointer<Int32>!) -> Bool { swap(old, new, value) }
public func OSAtomicCompareAndSwap64(_ old: Int64, _ new: Int64, _ value: UnsafeMutablePointer<Int64>!) -> Bool { swap(old, new, value) }
public func OSAtomicCompareAndSwap64Barrier(_ old: Int64, _ new: Int64, _ value: UnsafeMutablePointer<Int64>!) -> Bool { swap(old, new, value) }

public struct __CFByteOrder: RawRepresentable, Sendable { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue } }
public let CFByteOrderUnknown = __CFByteOrder(rawValue: 0), CFByteOrderLittleEndian = __CFByteOrder(rawValue: 1), CFByteOrderBigEndian = __CFByteOrder(rawValue: 2)
@_disfavoredOverload public func CFByteOrderGetCurrent() -> UInt32 { 1.littleEndian == 1 ? 1 : 2 }

extension Unmanaged {
    /// There are no pools: what was to go with one is kept.
    public func autorelease() -> Unmanaged<Instance> { self }
}
extension NSObjectProtocol {
    /// Nothing is found by name.
    @discardableResult public func perform(_ selector: Selector!) -> Unmanaged<NSObject>! { nil }
}

/// An object's class by name, kept for good: what is asked for once is asked for again.
private nonisolated(unsafe) var classNames: [String: UnsafePointer<CChar>] = [:]
public func object_getClassName(_ object: Any?) -> UnsafePointer<CChar> {
    className(object.map { String(describing: type(of: $0)) } ?? "nil")
}
func className(_ name: String) -> UnsafePointer<CChar> {
    atoms.lock(); defer { atoms.unlock() }
    if let kept = classNames[name] { return kept }
    let made = UnsafePointer(strdup(name)!); classNames[name] = made; return made
}

/// A Core Foundation string's text, where the compiler does not know the one for the other (`CGColorSpace.sRGB as String`).
public func _text(_ string: CoreFoundation.CFString) -> String {
    let length = CFStringGetLength(string); var units = [UniChar](repeating: 0, count: length)
    CFStringGetCharacters(string, CoreFoundation.CFRange(location: 0, length: length), &units)
    return String(decoding: units, as: UTF16.self)
}

// MARK: - Core Foundation's data, which is NSData here

@_disfavoredOverload public func CFDataGetBytePtr(_ data: CFData?) -> UnsafePointer<UInt8>? { data?.bytes.assumingMemoryBound(to: UInt8.self) }
@_disfavoredOverload public func CFDataGetLength(_ data: CFData?) -> Int { data?.length ?? 0 }

// MARK: - What Objective-C's bridge does unasked

public func _numbers(_ v: [NSNumber]) -> [NSNumber] { v }
public func _numbers(_ v: [Int]) -> [NSNumber] { v.map { NSNumber(value: $0) } }
public func _numbers(_ v: [Double]) -> [NSNumber] { v.map { NSNumber(value: $0) } }
public func _numbers(_ v: [Float]) -> [NSNumber] { v.map { NSNumber(value: $0) } }
public func _numbers(_ v: [CGFloat]) -> [NSNumber] { v.map { NSNumber(value: Double($0)) } }
public func _numbers(_ v: [Bool]) -> [NSNumber] { v.map { NSNumber(value: $0) } }
public func _optional<T>(_ value: T?) -> T? { value }
/// `Self` in an extension of an Objective-C class.
public func _made<T>(_ object: Any?) -> T? { object as? T }

extension CocoaError.Code { /// Core Data's, of its store.
    public static var sqlite: CocoaError.Code { CocoaError.Code(rawValue: 134180) } }
extension UUID {
    /// (NSUUID's initializer takes none as well.)
    public init(uuidBytes bytes: UnsafePointer<UInt8>?) { self = bytes.map { $0.withMemoryRebound(to: uuid_t.self, capacity: 1) { UUID(uuid: $0.pointee) } } ?? UUID() }
}
@_disfavoredOverload public func CFArrayGetCount(_ array: NSArray?) -> Int { array?.count ?? 0 }
/// An element as its address, for the caller to say what it is: held by the array.
@_disfavoredOverload public func CFArrayGetValueAtIndex(_ array: NSArray?, _ index: Int) -> UnsafeRawPointer! { array.flatMap { held(in: $0, at: index) } }
/// What a collection holds, itself: asked for by Foundation's calls, one comes back as a copy nobody holds.
private func held(in array: NSArray, at index: Int) -> UnsafeRawPointer? {
    guard index >= 0, index < array.count else { return nil }
    let all = Mirror(reflecting: array).children
    return UnsafeRawPointer(Unmanaged.passUnretained(all[all.index(all.startIndex, offsetBy: index)].value as AnyObject).toOpaque())
}
@_disfavoredOverload public func CFDictionarySetValue(_ dictionary: NSMutableDictionary?, _ key: UnsafeRawPointer!, _ value: UnsafeRawPointer!) {
    let object = { (p: UnsafeRawPointer) in Unmanaged<AnyObject>.fromOpaque(p).takeUnretainedValue() }
    guard let dictionary, let name = object(key) as? NSString else { return }
    dictionary[name] = object(value)
}
/// A value as its address, held by the dictionary.
@_disfavoredOverload public func CFDictionaryGetValue(_ dictionary: NSDictionary?, _ key: UnsafeRawPointer!) -> UnsafeRawPointer! {
    guard let dictionary, let key, let name = Unmanaged<AnyObject>.fromOpaque(key).takeUnretainedValue() as? NSObject else { return nil }
    for case let (each, value) as (NSObject, AnyObject) in Mirror(reflecting: dictionary).children.lazy.map(\.value) where each == name { return UnsafeRawPointer(Unmanaged.passUnretained(value).toOpaque()) }
    return nil
}
@_disfavoredOverload public func CFDictionaryGetValueIfPresent(_ dictionary: NSDictionary?, _ key: UnsafeRawPointer!, _ value: UnsafeMutablePointer<UnsafeRawPointer?>?) -> Bool {
    guard let found = CFDictionaryGetValue(dictionary, key) else { return false }
    value?.pointee = found; return true
}

extension CGFloat {
    public init(truncating number: NSNumber) { self.init(number.doubleValue) }
    public init?(exactly number: NSNumber) { self.init(number.doubleValue) }
}
extension Formatter {
    /// A number's or a date's formatter by its own reading; no other says how it reads.
    public func _motuObjectValue(_ object: UnsafeMutablePointer<AnyObject?>?, for text: String, errorDescription error: Any?) -> Bool {
        let value: AnyObject? = (self as? NumberFormatter)?.number(from: text) ?? (self as? DateFormatter)?.date(from: text).map { NSDate(timeIntervalSinceReferenceDate: $0.timeIntervalSinceReferenceDate) }
        object?.pointee = value; return value != nil
    }
}

extension NSMutableDictionary {
    /// Written by a key that is copied, as in Objective-C.
    public subscript(key: any NSCopying) -> Any? { get { object(forKey: key) } set { if let newValue { setObject(newValue, forKey: key as! NSObject) } else { removeObject(forKey: key) } } }
}

/// A set written as a list, `[one, two]`, as Objective-C's is on iOS.
public protocol _MotuListedSet: ExpressibleByArrayLiteral where ArrayLiteralElement == Any { static func _listed(_ elements: [Any]) -> Any }
extension _MotuListedSet { public init(arrayLiteral elements: Any...) { self = Self._listed(elements) as! Self } }
extension NSSet: _MotuListedSet {
    public static func _listed(_ elements: [Any]) -> Any { self == NSSet.self ? NSSet(array: elements) : NSMutableSet(array: elements) }
}

extension Bundle {
    /// The app's languages, the device's first where it has it, else the one it was written in.
    public var _motuPreferredLocalizations: [String] {
        let first = ["en", developmentLocalization ?? "en"].first(where: localizations.contains) ?? preferredLocalizations.first ?? "en"
        return [first] + preferredLocalizations.filter { $0 != first }
    }
    /// A Mac's gives URLs, and Foundation's NSURLs here.
    @_optimize(none) public func _motuURLs(forResourcesWithExtension ext: String?, subdirectory: String?) -> [URL]? { urls(forResourcesWithExtension: ext, subdirectory: subdirectory)?.map { $0 as URL } }
    @_optimize(none) public func _motuURLs(forResourcesWithExtension ext: String?, subdirectory: String?, localization: String?) -> [URL]? { urls(forResourcesWithExtension: ext, subdirectory: subdirectory, localization: localization)?.map { $0 as URL } }
}
/// Key-value coding, of what holds its values by name.
public func _value(of object: Any?, forKey key: String) -> Any? {
    if let values = object as? [String: Any] { return values[key] }
    return (object as? NSObject)?.value(forKey: key)
}
public func _value(of object: Any?, forKeyPath path: String) -> Any? { path.split(separator: ".").reduce(object) { _value(of: $0, forKey: String($1)) } }
/// `x as NSNumber`.
public func _number(_ value: Any) -> NSNumber {
    switch value {
    case let n as NSNumber: return n
    case let v as Bool: return NSNumber(value: v)
    case let v as CGFloat: return NSNumber(value: Double(v))
    case let v as Double: return NSNumber(value: v)
    case let v as Float: return NSNumber(value: v)
    case let v as UInt64: return NSNumber(value: v)
    case let v as UInt: return NSNumber(value: v)
    case let v as any BinaryInteger: return NSNumber(value: Int64(truncatingIfNeeded: v))
    default: return 0
    }
}
extension Range where Bound == AttributedString.Index {
    public init?(_ range: NSRange, in string: some AttributedStringProtocol) {
        let text = String(string.characters[...])
        guard let of = Range<String.Index>(range, in: text) else { return nil }
        let start = string.characters.index(string.startIndex, offsetBy: text.distance(from: text.startIndex, to: of.lowerBound))
        self = start ..< string.characters.index(start, offsetBy: text.distance(from: of.lowerBound, to: of.upperBound))
    }
}
extension CocoaError.Code { // Core Data's, of what is not valid.
    public static var managedObjectValidation: CocoaError.Code { .init(rawValue: 1550) }
    public static var validationMultipleErrors: CocoaError.Code { .init(rawValue: 1560) }
    public static var validationMissingMandatoryProperty: CocoaError.Code { .init(rawValue: 1570) }
    public static var validationRelationshipLacksMinimumCount: CocoaError.Code { .init(rawValue: 1580) }
    public static var validationRelationshipExceedsMaximumCount: CocoaError.Code { .init(rawValue: 1590) }
    public static var validationRelationshipDeniedDelete: CocoaError.Code { .init(rawValue: 1600) }
    public static var validationNumberTooLarge: CocoaError.Code { .init(rawValue: 1610) }
    public static var validationNumberTooSmall: CocoaError.Code { .init(rawValue: 1620) }
    public static var validationDateTooLate: CocoaError.Code { .init(rawValue: 1630) }
    public static var validationDateTooSoon: CocoaError.Code { .init(rawValue: 1640) }
    public static var validationInvalidDate: CocoaError.Code { .init(rawValue: 1650) }
    public static var validationStringTooLong: CocoaError.Code { .init(rawValue: 1660) }
    public static var validationStringTooShort: CocoaError.Code { .init(rawValue: 1670) }
    public static var validationStringPatternMatching: CocoaError.Code { .init(rawValue: 1680) }
    public static var persistentStoreSave: CocoaError.Code { .init(rawValue: 134030) }
    public static var managedObjectMerge: CocoaError.Code { .init(rawValue: 133020) }
}
/// The length of a name `uname` fills in, and what a library's version is where there is none.
public let _SYS_NAMELEN: Int32 = 256
public func NSVersionOfRunTimeLibrary(_ name: UnsafePointer<CChar>!) -> Int32 { -1 }
public func NSVersionOfLinkTimeLibrary(_ name: UnsafePointer<CChar>!) -> Int32 { -1 }
