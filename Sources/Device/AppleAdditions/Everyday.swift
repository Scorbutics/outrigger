// What apps ask of iOS's Foundation and Dispatch every day, and Linux's have not (docs/ios-app-survey.md, "A hundred apps at once").
import CoreFoundation
import Foundation
#if os(WASI)
import WASILibc
#else
import Dispatch
import FoundationNetworking
import Glibc
#endif

// MARK: - Dispatch's units

public let NSEC_PER_SEC: UInt64 = 1_000_000_000, NSEC_PER_MSEC: UInt64 = 1_000_000, USEC_PER_SEC: UInt64 = 1_000_000, NSEC_PER_USEC: UInt64 = 1000, MSEC_PER_SEC: UInt64 = 1000

// MARK: - The empty initializers every Objective-C class has

extension Progress { public convenience init(_ nothing: Void = ()) { self.init(totalUnitCount: 0) } }

// MARK: - The app's folders by name

extension URL {
    private static func folder(_ directory: FileManager.SearchPathDirectory, _ name: String) -> URL {
        FileManager.default.urls(for: directory, in: .userDomainMask).first ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent(name, isDirectory: true)
    }
    public static var downloadsDirectory: URL { folder(.downloadsDirectory, "Downloads") }
    public static var picturesDirectory: URL { folder(.picturesDirectory, "Pictures") }
    public static var moviesDirectory: URL { folder(.moviesDirectory, "Movies") }
    public static var musicDirectory: URL { folder(.musicDirectory, "Music") }
    public static var desktopDirectory: URL { folder(.desktopDirectory, "Desktop") }
    public static var sharedPublicDirectory: URL { folder(.sharedPublicDirectory, "Public") }
    public static var applicationDirectory: URL { folder(.applicationDirectory, "Applications") }
    public static var trashDirectory: URL { folder(.trashDirectory, ".Trash") }
    public static var userDirectory: URL { folder(.userDirectory, "Users") }
}

// MARK: - Bookmarks: a file's path, kept as bytes

extension URL {
    public struct BookmarkCreationOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let minimalBookmark = Self(rawValue: 1 << 9), suitableForBookmarkFile = Self(rawValue: 1 << 10), withSecurityScope = Self(rawValue: 1 << 11), securityScopeAllowOnlyReadAccess = Self(rawValue: 1 << 12), withoutImplicitSecurityScope = Self(rawValue: 1 << 29)
    }
    public struct BookmarkResolutionOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let withoutUI = Self(rawValue: 1 << 8), withoutMounting = Self(rawValue: 1 << 9), withSecurityScope = Self(rawValue: 1 << 10), withoutImplicitStartAccessing = Self(rawValue: 1 << 15)
    }
    public func bookmarkData(options: BookmarkCreationOptions = [], includingResourceValuesForKeys keys: Set<URLResourceKey>? = nil, relativeTo url: URL? = nil) throws -> Data {
        guard isFileURL, FileManager.default.fileExists(atPath: path) else { throw CocoaError(.fileReadNoSuchFile, userInfo: [NSURLErrorKey: self]) }
        return Data("motu-bookmark:\(path)".utf8)
    }
    public init(resolvingBookmarkData data: Data, options: BookmarkResolutionOptions = [], relativeTo url: URL? = nil, bookmarkDataIsStale: inout Bool) throws {
        guard let text = String(data: data, encoding: .utf8), text.hasPrefix("motu-bookmark:") else { throw CocoaError(.fileReadCorruptFile) }
        let path = String(text.dropFirst("motu-bookmark:".count))
        guard FileManager.default.fileExists(atPath: path) else { throw CocoaError(.fileReadNoSuchFile) }
        bookmarkDataIsStale = false
        self.init(fileURLWithPath: path)
    }
    /// The same, by its Objective-C out parameter.
    public init(resolvingBookmarkData data: Data, options: BookmarkResolutionOptions = [], relativeTo url: URL? = nil) throws {
        var stale = false; try self.init(resolvingBookmarkData: data, options: options, relativeTo: url, bookmarkDataIsStale: &stale)
    }
}

// MARK: - Files read and written one at a time

/// Who shows a file, and would be told of what others do to it: no one else does, here.
public protocol NSFilePresenter: NSObjectProtocol {
    var presentedItemURL: URL? { get }
    var presentedItemOperationQueue: OperationQueue { get }
    func presentedItemDidChange()
    func presentedItemDidMove(to newURL: URL)
    func accommodatePresentedItemDeletion(completionHandler: @escaping @Sendable ((any Error)?) -> Void)
    func presentedSubitemDidChange(at url: URL)
    func presentedSubitemDidAppear(at url: URL)
    func savePresentedItemChanges(completionHandler: @escaping @Sendable ((any Error)?) -> Void)
    func relinquishPresentedItem(toReader reader: @escaping @Sendable ((@Sendable () -> Void)?) -> Void)
    func relinquishPresentedItem(toWriter writer: @escaping @Sendable ((@Sendable () -> Void)?) -> Void)
}
extension NSFilePresenter {
    public func presentedItemDidChange() {}
    public func presentedItemDidMove(to newURL: URL) {}
    public func accommodatePresentedItemDeletion(completionHandler: @escaping @Sendable ((any Error)?) -> Void) { completionHandler(nil) }
    public func presentedSubitemDidChange(at url: URL) {}
    public func presentedSubitemDidAppear(at url: URL) {}
    public func savePresentedItemChanges(completionHandler: @escaping @Sendable ((any Error)?) -> Void) { completionHandler(nil) }
    public func relinquishPresentedItem(toReader reader: @escaping @Sendable ((@Sendable () -> Void)?) -> Void) { reader(nil) }
    public func relinquishPresentedItem(toWriter writer: @escaping @Sendable ((@Sendable () -> Void)?) -> Void) { writer(nil) }
}

/// One process, one container: each access runs at once.
open class NSFileCoordinator: NSObject, @unchecked Sendable {
    public struct ReadingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let withoutChanges = Self(rawValue: 1), resolvesSymbolicLink = Self(rawValue: 2), immediatelyAvailableMetadataOnly = Self(rawValue: 4), forUploading = Self(rawValue: 8)
    }
    public struct WritingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let forDeleting = Self(rawValue: 1), forMoving = Self(rawValue: 2), forMerging = Self(rawValue: 4), forReplacing = Self(rawValue: 8), contentIndependentMetadataOnly = Self(rawValue: 16)
    }
    nonisolated(unsafe) private static var presenters: [any NSFilePresenter] = []
    open class var filePresenters: [any NSFilePresenter] { presenters }
    open class func addFilePresenter(_ presenter: any NSFilePresenter) { presenters.append(presenter) }
    open class func removeFilePresenter(_ presenter: any NSFilePresenter) { presenters.removeAll { $0 === presenter } }
    open var purposeIdentifier = UUID().uuidString
    public init(filePresenter: (any NSFilePresenter)? = nil) {}
    open func coordinate(readingItemAt url: URL, options: ReadingOptions = [], error outError: UnsafeMutablePointer<NSError?>?, byAccessor reader: (URL) -> Void) { reader(url) }
    open func coordinate(writingItemAt url: URL, options: WritingOptions = [], error outError: UnsafeMutablePointer<NSError?>?, byAccessor writer: (URL) -> Void) { writer(url) }
    open func coordinate(readingItemAt a: URL, options: ReadingOptions = [], writingItemAt b: URL, options writing: WritingOptions = [], error outError: UnsafeMutablePointer<NSError?>?, byAccessor both: (URL, URL) -> Void) { both(a, b) }
    open func coordinate(writingItemAt a: URL, options: WritingOptions = [], writingItemAt b: URL, options second: WritingOptions = [], error outError: UnsafeMutablePointer<NSError?>?, byAccessor both: (URL, URL) -> Void) { both(a, b) }
    open func item(at oldURL: URL, willMoveTo newURL: URL) {}
    open func item(at oldURL: URL, didMoveTo newURL: URL) {}
    open func cancel() {}
}

// MARK: - What may be dragged, copied or shared

extension NSItemProviderWriting {
    fileprivate static func text(_ s: String, _ done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? { done(Data(s.utf8), nil); return nil }
}
extension NSString: NSItemProviderWriting, NSItemProviderReading {
    public static var writableTypeIdentifiersForItemProvider: [String] { ["public.utf8-plain-text"] }
    public static var readableTypeIdentifiersForItemProvider: [String] { ["public.utf8-plain-text", "public.plain-text", "public.text"] }
    public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? { Self.text(_bridgeToSwift(), done) }
    public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> Self { NSString(string: String(decoding: data, as: UTF8.self)) as! Self }
}
extension NSURL: NSItemProviderWriting, NSItemProviderReading {
    public static var writableTypeIdentifiersForItemProvider: [String] { ["public.url"] }
    public static var readableTypeIdentifiersForItemProvider: [String] { ["public.url", "public.file-url"] }
    public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? { Self.text(absoluteString, done) }
    public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> Self {
        guard let url = NSURL(string: String(decoding: data, as: UTF8.self)) else { throw CocoaError(.coderReadCorrupt) }
        return url as! Self
    }
}
extension NSAttributedString: NSItemProviderWriting {
    public static var writableTypeIdentifiersForItemProvider: [String] { ["public.utf8-plain-text"] }
    public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? { Self.text(string, done) }
}

// MARK: - Core Foundation's notifications: between processes, of which there is one

public final class CFNotificationCenter: NSObject, @unchecked Sendable {
    static let darwin = CFNotificationCenter(), local = CFNotificationCenter()
    private let lock = NSLock()
    private var observers: [(observer: UnsafeRawPointer?, name: String?, call: CFNotificationCallback)] = []
    func add(_ o: UnsafeRawPointer?, _ name: String?, _ call: @escaping CFNotificationCallback) { lock.withLock { observers.append((o, name, call)) } }
    func remove(_ o: UnsafeRawPointer?, _ name: String?) { lock.withLock { observers.removeAll { $0.observer == o && (name == nil || $0.name == name) } } }
    func post(_ name: CFNotificationName, _ object: UnsafeRawPointer?, _ info: NSDictionary?) {
        for o in lock.withLock({ observers }) where o.name == nil || o.name == "\(name.rawValue)" { o.call(self, o.observer.map { UnsafeMutableRawPointer(mutating: $0) }, name, object, info) }
    }
}
public typealias CFNotificationCallback = (CFNotificationCenter?, UnsafeMutableRawPointer?, CFNotificationName?, UnsafeRawPointer?, NSDictionary?) -> Void
public struct CFNotificationName: RawRepresentable, Hashable, @unchecked Sendable {
    public let rawValue: NSString
    public init(rawValue: NSString) { self.rawValue = rawValue }
    public init(_ rawValue: NSString) { self.rawValue = rawValue }
}
public enum CFNotificationSuspensionBehavior: Int, Sendable { case drop = 1, coalesce, hold, deliverImmediately }
@_disfavoredOverload public func CFNotificationCenterGetDarwinNotifyCenter() -> CFNotificationCenter! { .darwin }
@_disfavoredOverload public func CFNotificationCenterGetLocalCenter() -> CFNotificationCenter! { .local }
@_disfavoredOverload public func CFNotificationCenterAddObserver(_ center: CFNotificationCenter!, _ observer: UnsafeRawPointer!, _ callBack: CFNotificationCallback!, _ name: NSString!, _ object: UnsafeRawPointer!, _ suspensionBehavior: CFNotificationSuspensionBehavior) { center.add(observer, name.map { "\($0)" }, callBack) }
@_disfavoredOverload public func CFNotificationCenterRemoveObserver(_ center: CFNotificationCenter!, _ observer: UnsafeRawPointer!, _ name: CFNotificationName!, _ object: UnsafeRawPointer!) { center.remove(observer, name.map { "\($0.rawValue)" }) }
@_disfavoredOverload public func CFNotificationCenterRemoveEveryObserver(_ center: CFNotificationCenter!, _ observer: UnsafeRawPointer!) { center.remove(observer, nil) }
@_disfavoredOverload public func CFNotificationCenterPostNotification(_ center: CFNotificationCenter!, _ name: CFNotificationName!, _ object: UnsafeRawPointer!, _ userInfo: NSDictionary!, _ deliverImmediately: Bool) { center.post(name, object, userInfo) }

// MARK: - A sum written as a text, worked out

/// NSExpression where a calculator uses it: numbers, + - * / **, brackets, and what is given for a name or a %@. `NSExpression`
/// is this one in an app's source (oracle/apps/sources.mjs), Foundation's being unavailable on Linux.
public final class MotuExpression: NSObject, @unchecked Sendable {
    private enum Token: Equatable { case number(Double, whole: Bool), op(String), name(String) }
    private let tokens: [Token]
    private let constant: Any?

    public init(forConstantValue value: Any?) { tokens = []; constant = value }
    public convenience init(format: String, _ arguments: Any...) { self.init(format: format, argumentArray: arguments) }
    public init(format: String, argumentArray arguments: [Any]) {
        var tokens: [Token] = [], given = arguments[...], text = Substring(format)
        while let c = text.first {
            if c.isWhitespace { text.removeFirst(); continue }
            if c == "%", text.count > 1 {
                let kind = text.dropFirst().first!
                if "@dfiKul".contains(kind) {
                    text = text.dropFirst(2)
                    while let l = text.first, "dfilu".contains(l), kind == "l" { text.removeFirst(); if l != "l" { break } }
                    let value = given.popFirst()
                    if let n = (value as? NSNumber)?.doubleValue ?? (value as? Int).map(Double.init) ?? value as? Double { tokens.append(.number(n, whole: value is Int)) }
                    else if let s = value as? String { tokens.append(.name(s)) }
                    continue
                }
            }
            if c.isNumber || c == "." {
                var s = ""
                while let d = text.first, d.isNumber || d == "." || d == "e" || d == "E" || ((d == "+" || d == "-") && (s.last == "e" || s.last == "E")) { s.append(d); text.removeFirst() }
                // As Objective-C raises for one it cannot read: the format is the program's own.
                guard let n = Double(s) else { fatalError("Unable to parse the format string \"\(format)\"") }
                tokens.append(.number(n, whole: !s.contains(where: { ".eE".contains($0) })))
            } else if text.hasPrefix("**") { tokens.append(.op("**")); text = text.dropFirst(2) }
            else if "+-*/()".contains(c) { tokens.append(.op(String(c))); text.removeFirst() }
            else if c.isLetter || c == "_" {
                var s = ""; while let d = text.first, d.isLetter || d.isNumber || d == "_" { s.append(d); text.removeFirst() }
                tokens.append(.name(s))
            } else { fatalError("Unable to parse the format string \"\(format)\"") }
        }
        self.tokens = tokens; constant = nil
        super.init()
        var at = 0
        guard sum(&at, [:]) != nil, at == tokens.count else { fatalError("Unable to parse the format string \"\(format)\"") }
    }

    public func expressionValue(with object: Any?, context: NSMutableDictionary?) -> Any? {
        if tokens.isEmpty { return constant }
        var at = 0; let names = object as? [String: Any] ?? [:]
        guard let (value, whole) = sum(&at, names) else { return nil }
        // Whole numbers stay whole, their division too, as NSNumber's do.
        return whole ? NSNumber(value: Int(value)) : NSNumber(value: value)
    }
    private func sum(_ at: inout Int, _ names: [String: Any]) -> (Double, Bool)? {
        guard var a = product(&at, names) else { return nil }
        while at < tokens.count, case let .op(o) = tokens[at], o == "+" || o == "-" {
            at += 1; guard let b = product(&at, names) else { return nil }
            a = (o == "+" ? a.0 + b.0 : a.0 - b.0, a.1 && b.1)
        }
        return a
    }
    private func product(_ at: inout Int, _ names: [String: Any]) -> (Double, Bool)? {
        guard var a = power(&at, names) else { return nil }
        while at < tokens.count, case let .op(o) = tokens[at], o == "*" || o == "/" {
            at += 1; guard let b = power(&at, names) else { return nil }
            let whole = a.1 && b.1 && !(o == "/" && b.0 == 0)
            let v = o == "*" ? a.0 * b.0 : a.0 / b.0
            a = (whole ? v.rounded(.towardZero) : v, whole)
        }
        return a
    }
    private func power(_ at: inout Int, _ names: [String: Any]) -> (Double, Bool)? {
        guard let a = unary(&at, names) else { return nil }
        guard at < tokens.count, tokens[at] == .op("**") else { return a }
        at += 1; guard let b = power(&at, names) else { return nil }
        return (Foundation.pow(a.0, b.0), a.1 && b.1 && b.0 >= 0)
    }
    private func unary(_ at: inout Int, _ names: [String: Any]) -> (Double, Bool)? {
        guard at < tokens.count else { return nil }
        defer { at += 1 }
        switch tokens[at] {
        case let .number(n, whole): return (n, whole)
        case let .name(s): return ((names[s] as? NSNumber)?.doubleValue ?? names[s] as? Double ?? Double(names[s] as? Int ?? 0), false)
        case .op("-"): at += 1; guard let v = unary(&at, names) else { return nil }; at -= 1; return (-v.0, v.1)
        case .op("+"): at += 1; guard let v = unary(&at, names) else { return nil }; at -= 1; return v
        case .op("("): at += 1; guard let v = sum(&at, names), at < tokens.count, tokens[at] == .op(")") else { return nil }; return v
        case .op: return nil
        }
    }
}

// MARK: - An Objective-C protocol's optional method that no one wrote

/// Its answer where the app's own protocol has one (oracle/apps/sources.mjs gives each such method this default): nothing, no,
/// none. On iOS the CALLER decides, by `delegate.asked?() ?? true`: here that `true` is not read.
public func _unanswered<T>() -> T {
    if let none = (T.self as? any ExpressibleByNilLiteral.Type)?.init(nilLiteral: ()) as? T { return none }
    for empty in [false, 0 as Int, 0.0 as Double, 0 as Float, CGFloat(0), "", CGSize.zero, CGRect.zero, CGPoint.zero] as [Any] { if let value = empty as? T, type(of: empty) == T.self { return value } }
    if let empty = (T.self as? any RangeReplaceableCollection.Type)?.init() as? T { return empty }
    fatalError("an optional method of the app's own protocol, asked for a \(T.self), was not written")
}

extension NSObject {
    /// The class itself, asked of the class.
    public class func classForCoder() -> AnyClass { self }
}

// MARK: - Core Foundation's reference date

/// 1970 to 2001, in seconds.
public let kCFAbsoluteTimeIntervalSince1970: Double = 978_307_200

// MARK: - Objective-C's methods, found by name: there are none

public typealias IMP = OpaquePointer
public typealias Method = OpaquePointer
extension NSObject {
    /// No class has a method to be found by its name.
    public func method(for name: Selector!) -> IMP! { nil }
}
public func class_getInstanceMethod(_ type: AnyClass?, _ name: Selector) -> Method? { nil }
public func class_getClassMethod(_ type: AnyClass?, _ name: Selector) -> Method? { nil }
public func class_addMethod(_ type: AnyClass?, _ name: Selector, _ body: IMP, _ types: UnsafePointer<CChar>?) -> Bool { false }
@discardableResult public func class_replaceMethod(_ type: AnyClass?, _ name: Selector, _ body: IMP, _ types: UnsafePointer<CChar>?) -> IMP? { nil }
public func method_getImplementation(_ method: Method) -> IMP { method }
public func method_getTypeEncoding(_ method: Method) -> UnsafePointer<CChar>? { nil }
@discardableResult public func method_setImplementation(_ method: Method, _ body: IMP) -> IMP { method }
public func method_exchangeImplementations(_ a: Method, _ b: Method) {}
public func object_getClass(_ object: Any?) -> AnyClass? { object.map { $0 as AnyObject }.map { type(of: $0) } }
public func class_getName(_ type: AnyClass?) -> UnsafePointer<CChar> { className(type.map { String(reflecting: $0) } ?? "nil") }
public func class_getSuperclass(_ type: AnyClass?) -> AnyClass? { type.flatMap { _getSuperclass($0) } }
/// No class is made while an app runs, and no object becomes another's.
public func objc_allocateClassPair(_ superclass: AnyClass?, _ name: UnsafePointer<CChar>, _ extraBytes: Int) -> AnyClass? { nil }
public func objc_registerClassPair(_ type: AnyClass) {}
@discardableResult public func object_setClass(_ object: Any?, _ type: AnyClass) -> AnyClass? { object_getClass(object) }
public func imp_implementationWithBlock(_ block: Any) -> IMP { OpaquePointer(bitPattern: 1)! }

// MARK: - iCloud's files: the ones here are all on the device

extension FileManager {
    public func startDownloadingUbiquitousItem(at url: URL) throws {}
    public func evictUbiquitousItem(at url: URL) throws {}
    public func isUbiquitousItem(at url: URL) -> Bool { false }
}
extension NSNotification.Name {
    public static let NSUbiquityIdentityDidChange = NSNotification.Name("NSUbiquityIdentityDidChangeNotification")
}
public final class NSFileAccessIntent: NSObject, @unchecked Sendable {
    public let url: URL
    init(_ url: URL) { self.url = url }
    public class func readingIntent(with url: URL, options: NSFileCoordinator.ReadingOptions = []) -> NSFileAccessIntent { .init(url) }
    public class func writingIntent(with url: URL, options: NSFileCoordinator.WritingOptions = []) -> NSFileAccessIntent { .init(url) }
}
extension NSFileCoordinator {
    public func coordinate(with intents: [NSFileAccessIntent], queue: OperationQueue, byAccessor accessor: @escaping @Sendable ((any Error)?) -> Void) { queue.addOperation { accessor(nil) } }
}

// MARK: - Notifications, waited for

extension NotificationCenter {
    /// What is posted from now on, one after another.
    public func notifications(named name: Notification.Name, object: AnyObject? = nil) -> Notifications { Notifications(self, name, object) }
    public final class Notifications: AsyncSequence, @unchecked Sendable {
        public typealias Element = Notification
        private let stream: AsyncStream<Posted>, token: any NSObjectProtocol, center: NotificationCenter
        struct Posted: @unchecked Sendable { let notification: Notification }
        init(_ center: NotificationCenter, _ name: Notification.Name, _ object: AnyObject?) {
            let (stream, posted) = AsyncStream.makeStream(of: Posted.self)
            self.stream = stream; self.center = center
            token = center.addObserver(forName: name, object: object, queue: nil) { posted.yield(Posted(notification: $0)) }
        }
        deinit { center.removeObserver(token) }
        public struct AsyncIterator: AsyncIteratorProtocol {
            // The sequence is observed for as long as someone iterates it.
            let sequence: Notifications; var of: AsyncStream<Posted>.AsyncIterator
            public mutating func next() async -> Notification? { await of.next()?.notification }
            public mutating func next(isolation actor: isolated (any Actor)?) async -> Notification? { await of.next(isolation: actor)?.notification }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(sequence: self, of: stream.makeAsyncIterator()) }
    }
}

#if !os(WASI)
// MARK: - A C stream whose bytes come from functions

public typealias fpos_t = Int64
private final class StreamFunctions {
    let cookie: UnsafeMutableRawPointer?
    let read: (@convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<CChar>?, Int32) -> Int32)?
    let write: (@convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?, Int32) -> Int32)?
    let seek: (@convention(c) (UnsafeMutableRawPointer?, Int64, Int32) -> Int64)?
    let close: (@convention(c) (UnsafeMutableRawPointer?) -> Int32)?
    init(_ c: UnsafeMutableRawPointer?, _ r: (@convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<CChar>?, Int32) -> Int32)?, _ w: (@convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?, Int32) -> Int32)?,
         _ s: (@convention(c) (UnsafeMutableRawPointer?, Int64, Int32) -> Int64)?, _ x: (@convention(c) (UnsafeMutableRawPointer?) -> Int32)?) { cookie = c; read = r; write = w; seek = s; close = x }
    static func of(_ p: UnsafeMutableRawPointer?) -> StreamFunctions { Unmanaged<StreamFunctions>.fromOpaque(p!).takeUnretainedValue() }
}
/// A file as Darwin's C takes it: one that did not open is let through to C, which answers it with an error here.
@discardableResult public func fseeko(_ file: UnsafeMutablePointer<FILE>?, _ offset: Int, _ whence: Int32) -> Int32 { file.map { Foundation.fseeko($0, offset, whence) } ?? -1 }
public func ftello(_ file: UnsafeMutablePointer<FILE>?) -> Int { file.map { Foundation.ftello($0) } ?? -1 }
@discardableResult public func fclose(_ file: UnsafeMutablePointer<FILE>?) -> Int32 { file.map { Foundation.fclose($0) } ?? -1 }
/// Darwin's, made of Linux's `fopencookie`.
public func funopen(_ cookie: UnsafeRawPointer?, _ read: (@convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<CChar>?, Int32) -> Int32)?, _ write: (@convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?, Int32) -> Int32)?,
                    _ seek: (@convention(c) (UnsafeMutableRawPointer?, Int64, Int32) -> Int64)?, _ close: (@convention(c) (UnsafeMutableRawPointer?) -> Int32)?) -> UnsafeMutablePointer<FILE>? {
    let own = Unmanaged.passRetained(StreamFunctions(UnsafeMutableRawPointer(mutating: cookie), read, write, seek, close))
    let functions = cookie_io_functions_t(
        read: { p, bytes, count in let f = StreamFunctions.of(p); return Int(f.read?(f.cookie, bytes, Int32(clamping: count)) ?? 0) },
        write: { p, bytes, count in let f = StreamFunctions.of(p); return Int(f.write?(f.cookie, bytes, Int32(clamping: count)) ?? 0) },
        seek: { p, offset, whence in
            let f = StreamFunctions.of(p); guard let seek = f.seek, let offset else { return -1 }
            let at = seek(f.cookie, Int64(offset.pointee), whence); guard at >= 0 else { return -1 }
            offset.pointee = Int(at); return 0
        },
        close: { p in let f = StreamFunctions.of(p), done = f.close?(f.cookie) ?? 0; Unmanaged<StreamFunctions>.fromOpaque(p!).release(); return done })
    guard let stream = fopencookie(own.toOpaque(), read == nil ? "wb" : write == nil ? "rb" : "rb+", functions) else { own.release(); return nil }
    return stream
}
#endif

// MARK: - What a value's Objective-C class provides

extension NSItemProvider {
    /// A Swift value that is an Objective-C class's (`URL`, `String`): asked for as the class, and given as the value.
    public func canLoadObject<T: _ObjectiveCBridgeable>(ofClass type: T.Type) -> Bool where T._ObjectiveCType: NSItemProviderReading { canLoadObject(ofClass: T._ObjectiveCType.self) }
    @discardableResult
    public func loadObject<T: _ObjectiveCBridgeable>(ofClass type: T.Type, completionHandler: @escaping @Sendable (T?, (any Error)?) -> Void) -> Progress where T._ObjectiveCType: NSItemProviderReading {
        loadObject(ofClass: T._ObjectiveCType.self) { object, error in
            var value: T?
            if let object = object as? T._ObjectiveCType { _ = T._conditionallyBridgeFromObjectiveC(object, result: &value) }
            completionHandler(value, error)
        }
    }
}
open class NSException: NSObject, @unchecked Sendable {
    public let name: NSExceptionName, reason: String?, userInfo: [AnyHashable: Any]?
    public init(name: NSExceptionName, reason: String?, userInfo: [AnyHashable: Any]? = nil) { self.name = name; self.reason = reason; self.userInfo = userInfo }
    open var callStackSymbols: [String] { [] }
    open var callStackReturnAddresses: [NSNumber] { [] }
    /// Nothing catches one in Swift: the program stops here, as it does on iOS.
    open func raise() { fatalError("\(name.rawValue): \(reason ?? "")") }
}
/// No handler is called: an uncaught exception is Objective-C's, and there are none.
public func NSSetUncaughtExceptionHandler(_ handler: ((NSException) -> Void)?) {}

#if !os(WASI)
extension URLSession {
    /// Named without its delegate, as a function to be passed on (`session.data(from:)`).
    public func data(from url: URL) async throws -> (Data, URLResponse) { try await data(for: URLRequest(url: url)) }
    public func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        try alive()
        // Foundation's own waits, in a task's cancelling, for the queue a transfer ends on, which waits for that task: a page
        // left as its answer came stopped the app for good (Melotune, one opening in a few). Here the cancelling waits for nothing.
        let transfer = Transfer()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                transfer.start(dataTask(with: request) { data, response, error in
                    if let data, let response, error == nil { continuation.resume(returning: (data, response)) }
                    else { continuation.resume(throwing: error ?? URLError(.badServerResponse)) }
                })
            }
        } onCancel: { transfer.cancel() }
    }
    private final class Transfer: @unchecked Sendable {
        private let lock = NSLock()
        private var task: URLSessionDataTask?
        private var isCancelled = false
        func start(_ task: URLSessionDataTask) {
            let isLate = lock.withLock { self.task = task; return isCancelled }
            task.resume()
            if isLate { cancel() }
        }
        func cancel() {
            guard let task = lock.withLock({ isCancelled = true; return self.task }) else { return }
            DispatchQueue.global().async { task.cancel() }
        }
    }
    /// A session that was closed gives an error; Foundation on Linux would stop the program. (Its flag is not public.)
    private func alive() throws {
        if Mirror(reflecting: self).children.contains(where: { $0.label == "invalidated" && $0.value as? Bool == true }) { throw URLError(.cancelled) }
    }
}
#endif
extension NSItemProvider {
    /// What it holds, as a file that is there while the handler runs.
    @discardableResult
    public func loadFileRepresentation(forTypeIdentifier typeIdentifier: String, completionHandler: @escaping @Sendable (URL?, (any Error)?) -> Void) -> Progress {
        loadDataRepresentation(forTypeIdentifier: typeIdentifier) { [suggestedName] data, error in
            guard let data else { completionHandler(nil, error); return }
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: folder) }
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let file = folder.appendingPathComponent(suggestedName ?? typeIdentifier); try data.write(to: file); completionHandler(file, nil)
            } catch { completionHandler(nil, error) }
        }
    }
}
#if !os(WASI)
/// Darwin's takes what `dlopen` gives, which may be none.
@discardableResult public func dlclose(_ handle: UnsafeMutableRawPointer?) -> Int32 { handle.map { Glibc.dlclose($0) } ?? -1 }
#endif
public let noErr: Int32 = 0

/// Text encodings by Core Foundation's numbers; Foundation's of one that has no number of its own is the same with the top bit set.
public typealias CFStringEncoding = UInt32
public enum CFStringEncodings: Int, Sendable { case dosLatinUS = 0x0400, dosJapanese = 0x0420, dosChineseSimplif = 0x0421, dosKorean = 0x0422, dosChineseTrad = 0x0423, GBK_95 = 0x0631, GB_18030_2000 = 0x0632, EUC_JP = 0x0920, EUC_CN = 0x0930, EUC_TW = 0x0931, EUC_KR = 0x0940, shiftJIS = 0x0A01, big5 = 0x0A03, big5_HKSCS_1999 = 0x0A06 }
/// Foundation's number of an encoding as Core Foundation's, and a name the Internet knows it by.
@_disfavoredOverload public func CFStringConvertNSStringEncodingToEncoding(_ encoding: UInt) -> CFStringEncoding {
    switch encoding {
    case 1: 0x0600
    case 3: 0x0920
    case 4: 0x0800_0100
    case 5: 0x0201
    case 8: 0x0A01
    case 9: 0x0202
    case 10: 0x0100
    case 12: 0x0500
    case 30: 0
    case 0x9000_0100: 0x1000_0100
    case 0x9400_0100: 0x1400_0100
    case 0x8c00_0100: 0x0c00_0100
    case 0x9800_0100: 0x1800_0100
    case 0x9c00_0100: 0x1c00_0100
    default: encoding & 0x8000_0000 != 0 ? CFStringEncoding(encoding & 0x7fff_ffff) : 0xffff_ffff
    }
}
@_disfavoredOverload public func CFStringConvertEncodingToIANACharSetName(_ encoding: CFStringEncoding) -> CFString! {
    let names: [CFStringEncoding: String] = [
        0x0600: "us-ascii", 0x0920: "euc-jp", 0x0800_0100: "utf-8", 0x0201: "iso-8859-1", 0x0202: "iso-8859-2", 0x0A01: "shift_jis", 0x0420: "cp932", 0x0100: "utf-16",
        0x0500: "windows-1252", 0: "macintosh", 0x1000_0100: "utf-16be", 0x1400_0100: "utf-16le", 0x0c00_0100: "utf-32", 0x1800_0100: "utf-32be", 0x1c00_0100: "utf-32le",
        0x0631: "gbk", 0x0632: "gb18030", 0x0930: "gb2312", 0x0940: "euc-kr", 0x0A03: "big5",
    ]
    return names[encoding].map { NSString(string: $0) }
}

public let kCFStringEncodingInvalidId: CFStringEncoding = 0xffff_ffff
/// The encoding of a name the Internet knows it by, whatever its case.
@_disfavoredOverload public func CFStringConvertIANACharSetNameToEncoding(_ name: CFString!) -> CFStringEncoding {
    let asked = "\(name ?? "")".lowercased()
    let others: [String: CFStringEncoding] = ["utf8": 0x0800_0100, "latin1": 0x0201, "ascii": 0x0600, "cp1252": 0x0500, "sjis": 0x0A01, "windows-31j": 0x0420, "iso_8859-1": 0x0201]
    if let other = others[asked] { return other }
    return ([0x0600, 0x0920, 0x0800_0100, 0x0201, 0x0202, 0x0A01, 0x0420, 0x0100, 0x0500, 0, 0x1000_0100, 0x1400_0100, 0x0c00_0100, 0x1800_0100, 0x1c00_0100, 0x0631, 0x0632, 0x0930, 0x0940, 0x0A03] as [CFStringEncoding])
        .first { CFStringConvertEncodingToIANACharSetName($0).map { "\($0)" } == asked } ?? kCFStringEncodingInvalidId
}

/// Which of Core Foundation's types an object is of: what tells a true or false from a number.
public typealias CFTypeID = UInt
@_disfavoredOverload public func CFBooleanGetTypeID() -> CFTypeID { 21 }
@_disfavoredOverload public func CFNumberGetTypeID() -> CFTypeID { 22 }
@_disfavoredOverload public func CFStringGetTypeID() -> CFTypeID { 7 }
@_disfavoredOverload public func CFArrayGetTypeID() -> CFTypeID { 19 }
@_disfavoredOverload public func CFDictionaryGetTypeID() -> CFTypeID { 18 }
@_disfavoredOverload public func CFDataGetTypeID() -> CFTypeID { 20 }
@_disfavoredOverload public func CFGetTypeID(_ object: AnyObject) -> CFTypeID {
    switch object {
    case let n as NSNumber: String(cString: n.objCType) == "c" ? 21 : 22
    case is NSString: 7
    case is NSArray: 19
    case is NSDictionary: 18
    case is NSData: 20
    default: 1
    }
}
/// The system's proxies: there are none.
@_disfavoredOverload public func CFNetworkCopySystemProxySettings() -> Unmanaged<CFDictionary>? { .passRetained(NSDictionary()) }

@_disfavoredOverload public func CFStringConvertEncodingToNSStringEncoding(_ encoding: CFStringEncoding) -> UInt {
    switch encoding {
    case 0x0600: 1 // ASCII
    case 0x0920: 3
    case 0x0800_0100: 4 // UTF-8
    case 0x0201: 5 // ISO Latin 1
    case 0x0A01, 0x0420: 8
    case 0x0500: 12 // Windows 1252
    case 0x0100: 10 // UTF-16
    default: UInt(encoding) | 0x8000_0000
    }
}

extension NSValue {
    /// A number kept as an address is that address.
    public var pointerValue: UnsafeMutableRawPointer? { (self as? NSNumber).flatMap { UnsafeMutableRawPointer(bitPattern: $0.uintValue) } }
}

extension NotificationCenter {
    /// `addObserver(forName:object:queue:using:)` as Objective-C's header has it: its closure is of whom it is written by, before Swift 6.
    @preconcurrency
    public func _motuObserve(forName name: NSNotification.Name?, object: Any?, queue: OperationQueue?, using block: @escaping @Sendable (Notification) -> Void) -> any NSObjectProtocol {
        addObserver(forName: name, object: object, queue: queue, using: block)
    }
}

// MARK: - A string made another by a transform

public typealias CFRange = CoreFoundation.CFRange
@_disfavoredOverload public func CFRangeMake(_ location: CFIndex, _ length: CFIndex) -> CFRange { CFRange(location: location, length: length) }
@_disfavoredOverload public func CFStringGetLength(_ string: CFString) -> CFIndex { string.length }
nonisolated(unsafe) public let kCFStringTransformToUnicodeName: CFString = "Any-Name"
nonisolated(unsafe) public let kCFStringTransformToLatin: CFString = "Any-Latin"
nonisolated(unsafe) public let kCFStringTransformStripDiacritics: CFString = "NFD; [:M:] Remove; NFC"
nonisolated(unsafe) public let kCFStringTransformStripCombiningMarks: CFString = "NFD; [:nonspacing mark:]Remove; NFC"
nonisolated(unsafe) public let kCFStringTransformMandarinLatin: CFString = "Han-Latin"
nonisolated(unsafe) public let kCFStringTransformToXMLHex: CFString = "Any-Hex/XML"
/// By the transform's ICU name, in the range given or in all of it; the range is then the new text's.
@_disfavoredOverload @discardableResult
public func CFStringTransform(_ string: CFMutableString, _ range: UnsafeMutablePointer<CFRange>?, _ transform: CFString, _ reverse: Bool) -> Bool {
    let part = range.map { NSRange(location: $0.pointee.location, length: $0.pointee.length) } ?? NSRange(location: 0, length: string.length)
    guard part.location >= 0, part.location + part.length <= string.length,
          let new = string.substring(with: part).applyingTransform(StringTransform(transform as String), reverse: reverse) else { return false }
    string.replaceCharacters(in: part, with: new)
    range?.pointee.length = (new as NSString).length
    return true
}

// MARK: - A text's words, by Core Foundation's tokenizer

public struct CFStringTokenizerTokenType: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let normal = Self(rawValue: 1), hasSubTokensMask = Self(rawValue: 2), hasDerivedSubTokensMask = Self(rawValue: 4), hasHasNumbersMask = Self(rawValue: 8)
    public static let hasNonLettersMask = Self(rawValue: 16), isCJWordMask = Self(rawValue: 32)
}
public let kCFStringTokenizerUnitWord: CFOptionFlags = 0, kCFStringTokenizerUnitSentence: CFOptionFlags = 1, kCFStringTokenizerUnitParagraph: CFOptionFlags = 2
public let kCFStringTokenizerUnitLineBreak: CFOptionFlags = 3, kCFStringTokenizerUnitWordBoundary: CFOptionFlags = 4
public let kCFStringTokenizerAttributeLatinTranscription: CFOptionFlags = 1 << 16, kCFStringTokenizerAttributeLanguage: CFOptionFlags = 1 << 17

/// The words are what is written together in one script; Chinese and Japanese have no spaces, and no dictionary is here
/// to tell their words: a character is one.
public final class CFStringTokenizer: @unchecked Sendable {
    fileprivate let text: NSString
    fileprivate var tokens: [(range: NSRange, isCJ: Bool)] = [], at = -1
    fileprivate init(_ text: NSString, _ range: NSRange, _ unit: CFOptionFlags) {
        self.text = text
        let part = text.substring(with: range)
        var offset = range.location
        func isCJ(_ c: Character) -> Bool { c.unicodeScalars.first.map { (0x3040 ... 0x30FF).contains($0.value) || (0x3400 ... 0x9FFF).contains($0.value) || (0x20000 ... 0x3FFFF).contains($0.value) } ?? false }
        var start: Int?
        func end() { if let from = start { tokens.append((NSRange(location: from, length: offset - from), false)) }; start = nil }
        for c in part {
            let length = c.utf16.count
            switch unit {
            case kCFStringTokenizerUnitParagraph: if c.isNewline { end() } else if start == nil { start = offset }
            case kCFStringTokenizerUnitSentence:
                if start == nil, !c.isWhitespace { start = offset }
                if ".!?。！？".contains(c) || c.isNewline { offset += length; end(); continue }
            default:
                if isCJ(c) { end(); tokens.append((NSRange(location: offset, length: length), true)) }
                else if c.isLetter || c.isNumber || (start != nil && (c == "'" || c == "’")) { if start == nil { start = offset } }
                else { end() }
            }
            offset += length
        }
        end()
    }
    fileprivate var type: CFStringTokenizerTokenType { tokens.indices.contains(at) ? (tokens[at].isCJ ? [.normal, .isCJWordMask] : .normal) : [] }
}
public func CFStringTokenizerCreate(_ allocator: Any?, _ string: NSString!, _ range: CFRange, _ options: CFOptionFlags, _ locale: Any?) -> CFStringTokenizer! {
    CFStringTokenizer(string, NSRange(location: range.location, length: range.length), options & 0xFFFF)
}
@discardableResult public func CFStringTokenizerAdvanceToNextToken(_ tokenizer: CFStringTokenizer!) -> CFStringTokenizerTokenType { tokenizer.at += 1; return tokenizer.type }
@discardableResult public func CFStringTokenizerGoToTokenAtIndex(_ tokenizer: CFStringTokenizer!, _ index: CFIndex) -> CFStringTokenizerTokenType {
    tokenizer.at = tokenizer.tokens.firstIndex { NSLocationInRange(index, $0.range) } ?? tokenizer.tokens.count
    return tokenizer.type
}
public func CFStringTokenizerGetCurrentTokenRange(_ tokenizer: CFStringTokenizer!) -> CFRange {
    guard tokenizer.tokens.indices.contains(tokenizer.at) else { return CFRange(location: kCFNotFound, length: 0) }
    let range = tokenizer.tokens[tokenizer.at].range
    return CFRange(location: range.location, length: range.length)
}
public func CFStringTokenizerCopyCurrentTokenAttribute(_ tokenizer: CFStringTokenizer!, _ attribute: CFOptionFlags) -> CFTypeRef! {
    guard attribute == kCFStringTokenizerAttributeLatinTranscription, tokenizer.tokens.indices.contains(tokenizer.at) else { return nil }
    return tokenizer.text.substring(with: tokenizer.tokens[tokenizer.at].range).applyingTransform(.toLatin, reverse: false).map { NSString(string: $0) }
}
