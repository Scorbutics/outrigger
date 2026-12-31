import Foundation

// Foundation's Bonjour, which Linux's does not have: nothing is found and nothing resolves, as on a network without any.

public protocol NetServiceDelegate: AnyObject {
    func netServiceWillPublish(_ sender: NetService)
    func netServiceDidPublish(_ sender: NetService)
    func netService(_ sender: NetService, didNotPublish errorDict: [String: NSNumber])
    func netServiceWillResolve(_ sender: NetService)
    func netServiceDidResolveAddress(_ sender: NetService)
    func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber])
    func netServiceDidStop(_ sender: NetService)
    func netService(_ sender: NetService, didUpdateTXTRecord data: Data)
}
extension NetServiceDelegate {
    public func netServiceWillPublish(_ sender: NetService) {}
    public func netServiceDidPublish(_ sender: NetService) {}
    public func netService(_ sender: NetService, didNotPublish errorDict: [String: NSNumber]) {}
    public func netServiceWillResolve(_ sender: NetService) {}
    public func netServiceDidResolveAddress(_ sender: NetService) {}
    public func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber]) {}
    public func netServiceDidStop(_ sender: NetService) {}
    public func netService(_ sender: NetService, didUpdateTXTRecord data: Data) {}
}
open class NetService: NSObject, @unchecked Sendable {
    public enum ErrorCode: Int, Sendable { case unknownError = -72000, collisionError, notFoundError, activityInProgress, badArgumentError, cancelledError, invalidError, timeoutError, missingRequiredConfigurationError }
    public struct Options: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let noAutoRename = Options(rawValue: 1), listenForConnections = Options(rawValue: 2) }
    public static let errorCode = "NSNetServicesErrorCode", errorDomain = "NSNetServicesErrorDomain"
    public let domain: String, type: String, name: String
    public private(set) var port: Int
    open weak var delegate: (any NetServiceDelegate)?
    open var includesPeerToPeer = false
    open var addresses: [Data]? { nil }
    open var hostName: String? { nil }
    private var record: Data?
    public init(domain: String, type: String, name: String, port: Int32) { self.domain = domain; self.type = type; self.name = name; self.port = Int(port) }
    public convenience init(domain: String, type: String, name: String) { self.init(domain: domain, type: type, name: name, port: -1) }
    open func publish() { publish(options: []) }
    open func publish(options: Options) { delegate?.netServiceWillPublish(self); delegate?.netServiceDidPublish(self) }
    open func resolve(withTimeout timeout: TimeInterval) {
        delegate?.netServiceWillResolve(self)
        DispatchQueue.main.asyncAfter(deadline: .now() + max(timeout, 0)) { [weak self] in
            guard let self else { return }
            self.delegate?.netService(self, didNotResolve: [Self.errorCode: NSNumber(value: ErrorCode.timeoutError.rawValue)])
        }
    }
    open func stop() { delegate?.netServiceDidStop(self) }
    open func schedule(in runLoop: RunLoop, forMode mode: RunLoop.Mode) {}
    open func remove(from runLoop: RunLoop, forMode mode: RunLoop.Mode) {}
    open func txtRecordData() -> Data? { record }
    @discardableResult open func setTXTRecord(_ data: Data?) -> Bool { record = data; return true }
    open func startMonitoring() {}
    open func stopMonitoring() {}
}
public protocol NetServiceBrowserDelegate: AnyObject {
    func netServiceBrowserWillSearch(_ browser: NetServiceBrowser)
    func netServiceBrowserDidStopSearch(_ browser: NetServiceBrowser)
    func netServiceBrowser(_ browser: NetServiceBrowser, didNotSearch errorDict: [String: NSNumber])
    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool)
    func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool)
}
extension NetServiceBrowserDelegate {
    public func netServiceBrowserWillSearch(_ browser: NetServiceBrowser) {}
    public func netServiceBrowserDidStopSearch(_ browser: NetServiceBrowser) {}
    public func netServiceBrowser(_ browser: NetServiceBrowser, didNotSearch errorDict: [String: NSNumber]) {}
    public func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {}
    public func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) {}
}
open class NetServiceBrowser: NSObject, @unchecked Sendable {
    open weak var delegate: (any NetServiceBrowserDelegate)?
    open var includesPeerToPeer = false
    open func searchForServices(ofType type: String, inDomain domain: String) { delegate?.netServiceBrowserWillSearch(self) }
    open func searchForBrowsableDomains() { delegate?.netServiceBrowserWillSearch(self) }
    open func stop() { delegate?.netServiceBrowserDidStopSearch(self) }
    open func schedule(in runLoop: RunLoop, forMode mode: RunLoop.Mode) {}
    open func remove(from runLoop: RunLoop, forMode mode: RunLoop.Mode) {}
}
