// CFNetwork's messages and socket streams, which Foundation brings on iOS: by its documentation.
public import CoreFoundation
@_exported import var CoreFoundation.kCFAllocatorDefault
public import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// MARK: - A message of HTTP, made or read

public final class CFHTTPMessage: @unchecked Sendable {
    fileprivate var start = "", headers: [(name: String, value: String)] = [], body = Data()
    fileprivate var unread = Data(), complete = true, ofRequest = true
    fileprivate var parts: [String] { start.split(separator: " ", maxSplits: 2).map(String.init) }

    /// What came of it, until its header ends: then its first line, its fields, and what is left is its body.
    fileprivate func read() -> Bool {
        guard !complete else { body.append(unread); unread = Data(); return true }
        guard let end = unread.firstRange(of: Data("\r\n\r\n".utf8)) else { return true }
        var lines = String(decoding: unread[..<end.lowerBound], as: UTF8.self).components(separatedBy: "\r\n")
        start = lines.removeFirst()
        guard ofRequest ? start.contains(" HTTP/") : start.hasPrefix("HTTP/") else { return false }
        for line in lines {
            guard let colon = line.firstIndex(of: ":") else { return false }
            set(String(line[..<colon]), line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces))
        }
        body = Data(unread[end.upperBound...]); unread = Data(); complete = true
        return true
    }
    fileprivate func set(_ name: String, _ value: String?) {
        let at = headers.firstIndex { $0.name.caseInsensitiveCompare(name) == .orderedSame }
        switch (at, value) {
        case (let at?, let value?): headers[at].value = value
        case (let at?, nil): headers.remove(at: at)
        case (nil, let value?): headers.append((name, value))
        case (nil, nil): break
        }
    }
}
nonisolated(unsafe) public let kCFHTTPVersion1_0 = NSString("HTTP/1.0"), kCFHTTPVersion1_1 = NSString("HTTP/1.1"), kCFHTTPVersion2_0 = NSString("HTTP/2.0")


@_disfavoredOverload public func CFHTTPMessageCreateRequest(_ allocator: CFAllocator?, _ method: NSString, _ url: NSURL, _ version: NSString) -> Unmanaged<CFHTTPMessage> {
    let message = CFHTTPMessage(), at = URLComponents(string: url.absoluteString ?? "")
    let path = (at?.percentEncodedPath).flatMap { $0.isEmpty ? nil : $0 } ?? "/"
    message.start = "\(method) \(path)\(at?.percentEncodedQuery.map { "?\($0)" } ?? "") \(version)"
    if let host = at?.host { message.set("Host", host + (at?.port.map { ":\($0)" } ?? "")) }
    return .passRetained(message)
}
@_disfavoredOverload public func CFHTTPMessageCreateResponse(_ allocator: CFAllocator?, _ status: Int, _ description: NSString?, _ version: NSString) -> Unmanaged<CFHTTPMessage> {
    let message = CFHTTPMessage(); message.ofRequest = false
    message.start = "\(version) \(status) \(description.map { "\($0)" } ?? HTTPURLResponse.localizedString(forStatusCode: status))"
    return .passRetained(message)
}
@_disfavoredOverload public func CFHTTPMessageCreateEmpty(_ allocator: CFAllocator?, _ isRequest: Bool) -> Unmanaged<CFHTTPMessage> {
    let message = CFHTTPMessage(); message.complete = false; message.ofRequest = isRequest
    return .passRetained(message)
}
@_disfavoredOverload public func CFHTTPMessageAppendBytes(_ message: CFHTTPMessage, _ bytes: UnsafePointer<UInt8>, _ count: Int) -> Bool { message.unread.append(bytes, count: count); return message.read() }
@_disfavoredOverload public func CFHTTPMessageIsHeaderComplete(_ message: CFHTTPMessage) -> Bool { message.complete }
@_disfavoredOverload public func CFHTTPMessageIsRequest(_ message: CFHTTPMessage) -> Bool { message.ofRequest }
@_disfavoredOverload public func CFHTTPMessageSetHeaderFieldValue(_ message: CFHTTPMessage, _ name: NSString, _ value: NSString?) { message.set("\(name)", value.map { "\($0)" }) }
@_disfavoredOverload public func CFHTTPMessageCopyHeaderFieldValue(_ message: CFHTTPMessage, _ name: NSString) -> Unmanaged<NSString>? {
    message.headers.first { $0.name.caseInsensitiveCompare("\(name)") == .orderedSame }.map { .passRetained(NSString(string: $0.value)) }
}
@_disfavoredOverload public func CFHTTPMessageCopyAllHeaderFields(_ message: CFHTTPMessage) -> Unmanaged<NSDictionary>? {
    guard message.complete else { return nil }
    let all = NSMutableDictionary(); for (name, value) in message.headers { all[NSString(string: name)] = NSString(string: value) }
    return .passRetained(all)
}
@_disfavoredOverload public func CFHTTPMessageSetBody(_ message: CFHTTPMessage, _ body: NSData) { message.body = Data(referencing: body) }
@_disfavoredOverload public func CFHTTPMessageCopyBody(_ message: CFHTTPMessage) -> Unmanaged<NSData>? { .passRetained(NSData(data: message.body)) }
@_disfavoredOverload public func CFHTTPMessageCopyRequestMethod(_ message: CFHTTPMessage) -> Unmanaged<NSString>? { message.ofRequest ? message.parts.first.map { .passRetained(NSString(string: $0)) } : nil }
@_disfavoredOverload public func CFHTTPMessageCopyResponseStatusLine(_ message: CFHTTPMessage) -> Unmanaged<NSString>? { message.ofRequest ? nil : .passRetained(NSString(string: message.start)) }
@_disfavoredOverload public func CFHTTPMessageGetResponseStatusCode(_ message: CFHTTPMessage) -> Int { message.ofRequest || message.parts.count < 2 ? 0 : Int(message.parts[1]) ?? 0 }
@_disfavoredOverload public func CFHTTPMessageCopySerializedMessage(_ message: CFHTTPMessage) -> Unmanaged<NSData>? {
    let head = ([message.start] + message.headers.map { "\($0.name): \($0.value)" }).joined(separator: "\r\n") + "\r\n\r\n"
    return .passRetained(NSData(data: Data(head.utf8) + message.body))
}

// MARK: - A pair of streams to a host

public typealias CFReadStream = InputStream
public typealias CFWriteStream = OutputStream
/// To no host: each says so when it is opened, as one whose host does not answer.
private let refused = URLError(.cannotConnectToHost)
private final class ReadsNothing: InputStream, @unchecked Sendable {
    override func open() { let to = delegate; queue(self).async { [self] in to?.stream(self, handle: .errorOccurred) } }
    override func close() {}
    override var streamError: (any Error)? { refused }
    override var streamStatus: Stream.Status { .error }
    override var hasBytesAvailable: Bool { false }
    override func read(_ buffer: UnsafeMutablePointer<UInt8>, maxLength len: Int) -> Int { -1 }
    override var delegate: (any StreamDelegate)? { get { told } set { told = newValue } }
    private weak var told: (any StreamDelegate)?
    var asked: DispatchQueue?
}
private final class WritesNothing: OutputStream, @unchecked Sendable {
    override func open() {}
    override func close() {}
    override var streamError: (any Error)? { refused }
    override var streamStatus: Stream.Status { .error }
    override var hasSpaceAvailable: Bool { false }
    override func write(_ buffer: UnsafePointer<UInt8>, maxLength len: Int) -> Int { -1 }
    override var delegate: (any StreamDelegate)? { get { told } set { told = newValue } }
    private weak var told: (any StreamDelegate)?
}
private func queue(_ stream: InputStream) -> DispatchQueue { (stream as? ReadsNothing)?.asked ?? .main }

@_disfavoredOverload public func CFStreamCreatePairWithSocketToHost(_ allocator: CFAllocator?, _ host: NSString, _ port: UInt32, _ read: UnsafeMutablePointer<Unmanaged<InputStream>?>?, _ write: UnsafeMutablePointer<Unmanaged<OutputStream>?>?) {
    read?.pointee = .passRetained(ReadsNothing(data: Data())); write?.pointee = .passRetained(WritesNothing(toMemory: ()))
}
@_disfavoredOverload public func CFReadStreamSetDispatchQueue(_ stream: InputStream, _ queue: DispatchQueue?) { (stream as? ReadsNothing)?.asked = queue }
@_disfavoredOverload public func CFWriteStreamSetDispatchQueue(_ stream: OutputStream, _ queue: DispatchQueue?) {}
public struct CFStreamPropertyKey: Hashable, RawRepresentable, @unchecked Sendable { public let rawValue: NSString; public init(rawValue: NSString) { self.rawValue = rawValue } }
@discardableResult public func CFReadStreamSetProperty(_ stream: InputStream, _ key: CFStreamPropertyKey, _ value: AnyObject?) -> Bool { false }
@discardableResult public func CFWriteStreamSetProperty(_ stream: OutputStream, _ key: CFStreamPropertyKey, _ value: AnyObject?) -> Bool { false }
@_disfavoredOverload public func CFReadStreamCopyProperty(_ stream: InputStream, _ key: CFStreamPropertyKey) -> AnyObject? { nil }
@_disfavoredOverload public func CFWriteStreamCopyProperty(_ stream: OutputStream, _ key: CFStreamPropertyKey) -> AnyObject? { nil }
nonisolated(unsafe) public let kCFStreamPropertySocketSecurityLevel = NSString("kCFStreamPropertySocketSecurityLevel"), kCFStreamSocketSecurityLevelNegotiatedSSL = NSString("kCFStreamSocketSecurityLevelNegotiatedSSL"), kCFStreamPropertySSLContext = NSString("kCFStreamPropertySSLContext"), kCFStreamPropertySSLSettings = NSString("kCFStreamPropertySSLSettings")
/// (What a Foundation stream is asked for by these two, a key of its own.)
public let kCFStreamPropertySSLPeerTrust = Stream.PropertyKey(rawValue: "kCFStreamPropertySSLPeerTrust"), kCFStreamSSLPeerName = Stream.PropertyKey(rawValue: "kCFStreamSSLPeerName")

/// Secure Transport's session, of which there is none.
public final class SSLContext: @unchecked Sendable {}
@discardableResult public func SSLGetPeerDomainNameLength(_ context: SSLContext, _ length: UnsafeMutablePointer<Int>) -> Int32 { length.pointee = 0; return -9809 }
@discardableResult public func SSLGetPeerDomainName(_ context: SSLContext, _ name: UnsafeMutablePointer<CChar>?, _ length: UnsafeMutablePointer<Int>) -> Int32 { length.pointee = 0; return -9809 }
@_disfavoredOverload public func CFErrorCreate(_ allocator: CFAllocator?, _ domain: NSString!, _ code: Int, _ info: NSDictionary?) -> NSError! {
    NSError(domain: "\(domain!)", code: code, userInfo: info.map { d in d.reduce(into: [String: Any]()) { $0["\($1.key)"] = $1.value } })
}

/// A proxy's settings, by name (CFNetwork's, which Foundation brings too).
public let kCFNetworkProxiesHTTPEnable = NSString(string: "HTTPEnable"), kCFNetworkProxiesHTTPProxy = NSString(string: "HTTPProxy"), kCFNetworkProxiesHTTPPort = NSString(string: "HTTPPort")
public let kCFNetworkProxiesProxyAutoConfigEnable = NSString(string: "ProxyAutoConfigEnable"), kCFNetworkProxiesProxyAutoConfigURLString = NSString(string: "ProxyAutoConfigURLString"), kCFNetworkProxiesProxyAutoDiscoveryEnable = NSString(string: "ProxyAutoDiscoveryEnable"), kCFNetworkProxiesHTTPSEnable = NSString(string: "HTTPSEnable"), kCFNetworkProxiesHTTPSProxy = NSString(string: "HTTPSProxy"), kCFNetworkProxiesHTTPSPort = NSString(string: "HTTPSPort"), kCFNetworkProxiesSOCKSEnable = NSString(string: "SOCKSEnable"), kCFNetworkProxiesSOCKSProxy = NSString(string: "SOCKSProxy"), kCFNetworkProxiesSOCKSPort = NSString(string: "SOCKSPort"), kCFNetworkProxiesExceptionsList = NSString(string: "ExceptionsList")
public let kCFProxyTypeKey = NSString(string: "kCFProxyTypeKey"), kCFProxyTypeNone = NSString(string: "kCFProxyTypeNone"), kCFProxyTypeHTTP = NSString(string: "kCFProxyTypeHTTP"), kCFProxyTypeHTTPS = NSString(string: "kCFProxyTypeHTTPS"), kCFProxyTypeSOCKS = NSString(string: "kCFProxyTypeSOCKS"), kCFProxyHostNameKey = NSString(string: "kCFProxyHostNameKey"), kCFProxyPortNumberKey = NSString(string: "kCFProxyPortNumberKey"), kCFProxyUsernameKey = NSString(string: "kCFProxyUsernameKey"), kCFProxyPasswordKey = NSString(string: "kCFProxyPasswordKey"), kCFProxyAutoConfigurationURLKey = NSString(string: "kCFProxyAutoConfigurationURLKey")
