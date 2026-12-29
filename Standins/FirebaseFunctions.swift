// Cloud Functions, as FirebaseCore.swift says of the rest: nothing leaves the process, so a call finds no server.
@_exported import FirebaseCore
import Foundation

public let FunctionsErrorDomain = "com.firebase.functions", FunctionsErrorDetailsKey = "details"
public enum FunctionsErrorCode: Int, Sendable { case OK = 0, cancelled, unknown, invalidArgument, deadlineExceeded, notFound, alreadyExists, permissionDenied, resourceExhausted, failedPrecondition, aborted, outOfRange, unimplemented, `internal`, unavailable, dataLoss, unauthenticated }
public final class HTTPSCallableResult: NSObject, @unchecked Sendable { public let data: Any; init(data: Any) { self.data = data } }
public final class HTTPSCallableOptions: NSObject, @unchecked Sendable { public let requireLimitedUseAppCheckTokens: Bool; public init(requireLimitedUseAppCheckTokens: Bool) { self.requireLimitedUseAppCheckTokens = requireLimitedUseAppCheckTokens } }
private let unavailable = NSError(domain: FunctionsErrorDomain, code: FunctionsErrorCode.unavailable.rawValue, userInfo: [NSLocalizedDescriptionKey: "UNAVAILABLE"])
public final class HTTPSCallable: NSObject, @unchecked Sendable {
    public var timeoutInterval: TimeInterval = 70
    public func call(_ data: Any? = nil, completion: @escaping (HTTPSCallableResult?, (any Error)?) -> Void) { DispatchQueue.main.async { completion(nil, unavailable) } }
    public func call(_ data: Any? = nil) async throws -> sending HTTPSCallableResult { throw unavailable }
}
public struct Callable<Request: Encodable, Response: Decodable>: Sendable {
    public var timeoutInterval: TimeInterval = 70
    public func call(_ data: Request, completion: @escaping (Result<Response, any Error>) -> Void) { DispatchQueue.main.async { completion(.failure(unavailable)) } }
    public func call(_ data: Request) async throws -> Response { throw unavailable }
    public func callAsFunction(_ data: Request) async throws -> Response { try await call(data) }
}
public final class Functions: NSObject, @unchecked Sendable {
    nonisolated(unsafe) private static let shared = Functions()
    public class func functions() -> Functions { shared }
    public class func functions(app: FirebaseApp) -> Functions { shared }
    public class func functions(region: String) -> Functions { shared }
    public class func functions(customDomain: String) -> Functions { shared }
    public class func functions(app: FirebaseApp, region: String) -> Functions { shared }
    public func httpsCallable(_ name: String) -> HTTPSCallable { HTTPSCallable() }
    public func httpsCallable(_ name: String, options: HTTPSCallableOptions) -> HTTPSCallable { HTTPSCallable() }
    public func httpsCallable(_ url: URL) -> HTTPSCallable { HTTPSCallable() }
    public func httpsCallable<Request: Encodable, Response: Decodable>(_ name: String, requestAs: Request.Type = Request.self, responseAs: Response.Type = Response.self) -> Callable<Request, Response> { Callable() }
    public func useEmulator(withHost host: String, port: Int) {}
}
