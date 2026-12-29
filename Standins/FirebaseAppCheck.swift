// Firebase's App Check, by the calls apps make: it vouches for the app to Google's servers, of which none is asked here.
import Foundation
@_exported import FirebaseCore

public class AppCheckToken: NSObject, @unchecked Sendable {
    public let token: String, expirationDate: Date
    public init(token: String, expirationDate: Date) { self.token = token; self.expirationDate = expirationDate }
}
public protocol AppCheckProvider: NSObjectProtocol {
    func getToken(completion handler: @escaping (AppCheckToken?, (any Error)?) -> Void)
}
public protocol AppCheckProviderFactory: NSObjectProtocol { func createProvider(with app: FirebaseApp) -> (any AppCheckProvider)? }

open class AppAttestProvider: NSObject, AppCheckProvider {
    public init?(app: FirebaseApp) {}
    public func getToken(completion handler: @escaping (AppCheckToken?, (any Error)?) -> Void) { handler(nil, AppCheckErrorCode.unsupported) }
}
open class DeviceCheckProvider: NSObject, AppCheckProvider {
    public init?(app: FirebaseApp) {}
    public func getToken(completion handler: @escaping (AppCheckToken?, (any Error)?) -> Void) { handler(nil, AppCheckErrorCode.unsupported) }
}
open class AppCheckDebugProvider: NSObject, AppCheckProvider {
    public init?(app: FirebaseApp) {}
    public func localDebugToken() -> String { "" }
    public func getToken(completion handler: @escaping (AppCheckToken?, (any Error)?) -> Void) { handler(nil, AppCheckErrorCode.unsupported) }
}
open class DeviceCheckProviderFactory: NSObject, AppCheckProviderFactory {
    public override init() {}
    public func createProvider(with app: FirebaseApp) -> (any AppCheckProvider)? { DeviceCheckProvider(app: app) }
}
open class AppCheckDebugProviderFactory: NSObject, AppCheckProviderFactory {
    public override init() {}
    public func createProvider(with app: FirebaseApp) -> (any AppCheckProvider)? { AppCheckDebugProvider(app: app) }
}
public enum AppCheckErrorCode: Int, Error { case unknown, serverUnreachable, invalidConfiguration, keychain, unsupported }

open class AppCheck: NSObject, @unchecked Sendable {
    private static let shared = AppCheck()
    public class func appCheck() -> AppCheck { shared }
    public class func appCheck(app: FirebaseApp) -> AppCheck? { shared }
    public class func setAppCheckProviderFactory(_ factory: (any AppCheckProviderFactory)?) {}
    public var isTokenAutoRefreshEnabled = false
    public func token(forcingRefresh: Bool, completion handler: @escaping (AppCheckToken?, (any Error)?) -> Void) { handler(nil, AppCheckErrorCode.unsupported) }
    public func token(forcingRefresh: Bool) async throws -> AppCheckToken { throw AppCheckErrorCode.unsupported }
}
extension Notification.Name { public static let AppCheckTokenDidChange = Notification.Name("FIRAppCheckAppCheckTokenDidChangeNotification") }
