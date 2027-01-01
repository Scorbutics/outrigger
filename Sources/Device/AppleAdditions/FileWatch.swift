// A file watched for changes (`DispatchSource.makeFileSystemObjectSource`): kqueue's on iOS, inotify's here.
#if !os(WASI)
import Dispatch
import Foundation

public protocol DispatchSourceFileSystemObject: AnyObject, DispatchSourceProtocol {
    var handle: Int32 { get }
    var data: DispatchSource.FileSystemEvent { get }
    var mask: DispatchSource.FileSystemEvent { get }
    /// The source underneath, on inotify's own descriptor, and what to do as it wakes and as it ends.
    var _source: any DispatchSourceRead { get }
    func _read()
    func _close()
}
/// Dispatch's own of these take no source but a DispatchSource: they are asked of the one underneath.
extension DispatchSourceFileSystemObject {
    public func setEventHandler(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], handler: (() -> Void)?) { _source.setEventHandler(qos: qos, flags: flags) { [weak self] in self?._read(); if self?.data.isEmpty == false { handler?() } } }
    public func setEventHandler(handler: DispatchWorkItem) { setEventHandler { handler.perform() } }
    public func setCancelHandler(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], handler: (() -> Void)?) { _source.setCancelHandler(qos: qos, flags: flags) { [self] in _close(); handler?() } }
    public func setCancelHandler(handler: DispatchWorkItem) { setCancelHandler { handler.perform() } }
    public func setRegistrationHandler(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], handler: (() -> Void)?) { _source.setRegistrationHandler(qos: qos, flags: flags, handler: handler) }
    public func setRegistrationHandler(handler: DispatchWorkItem) { _source.setRegistrationHandler(handler: handler) }
    public func cancel() { _source.cancel() }
    public func resume() { _source.resume() }
    public func suspend() { _source.suspend() }
    public func activate() { _source.activate() }
    public var isCancelled: Bool { _source.isCancelled }
}

/// inotify's word for each of kqueue's.
private let words: [(DispatchSource.FileSystemEvent, UInt32)] = [(.delete, 0x400), (.write, 0x2), (.extend, 0x2), (.attrib, 0x4), (.link, 0x4), (.rename, 0x800)]

extension DispatchSource {
    public class func makeFileSystemObjectSource(fileDescriptor: Int32, eventMask: FileSystemEvent, queue: DispatchQueue? = nil) -> any DispatchSourceFileSystemObject {
        FileSystemSource(fileDescriptor, eventMask, queue)
    }
}
private final class FileSystemSource: NSObject, DispatchSourceFileSystemObject, @unchecked Sendable {
    let handle: Int32, mask: DispatchSource.FileSystemEvent
    private(set) var data: DispatchSource.FileSystemEvent = []
    private let watch: Int32
    let _source: any DispatchSourceRead
    init(_ file: Int32, _ mask: DispatchSource.FileSystemEvent, _ queue: DispatchQueue?) {
        handle = file; self.mask = mask; watch = inotify_init1(Int32(O_NONBLOCK | O_CLOEXEC))
        let asked = words.reduce(UInt32(0)) { mask.contains($1.0) ? $0 | $1.1 : $0 }
        // The file the descriptor has open, whatever its path is by now.
        if asked != 0 { _ = inotify_add_watch(watch, "/proc/self/fd/\(file)", asked) }
        _source = DispatchSource.makeReadSource(fileDescriptor: watch, queue: queue); super.init()
        setCancelHandler(handler: nil as (() -> Void)?)
    }
    func _read() {
        var bytes = [UInt8](repeating: 0, count: 4096), seen = UInt32(0), at = 0
        let count = Foundation.read(watch, &bytes, bytes.count)
        while at + 16 <= count { // struct inotify_event: wd, mask, cookie, len, name
            seen |= bytes.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: at + 4, as: UInt32.self) }
            at += 16 + Int(bytes.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: at + 12, as: UInt32.self) })
        }
        data = words.reduce([]) { seen & $1.1 != 0 && mask.contains($1.0) ? $0.union($1.0) : $0 }
    }
    func _close() { close(watch) }
}
#endif
