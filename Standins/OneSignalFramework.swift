// OneSignal's notifications by its public documentation: no device is registered and nothing is sent.
import Foundation
import UIKit

public enum ONE_S_LOG_LEVEL: Int, Sendable { case LL_NONE, LL_FATAL, LL_ERROR, LL_WARN, LL_INFO, LL_DEBUG, LL_VERBOSE }
public final class OSUser: @unchecked Sendable {
    public var onesignalId: String? { nil }
    public var externalId: String? { nil }
    public func addTag(key: String, value: String) {}
    public func addTags(_ tags: [String: String]) {}
    public func removeTag(_ key: String) {}
    public func removeTags(_ keys: [String]) {}
    public func getTags() -> [String: String] { [:] }
    public func addAlias(label: String, id: String) {}
    public func removeAlias(_ label: String) {}
    public func addEmail(_ email: String) {}
    public func removeEmail(_ email: String) {}
    public func addSms(_ number: String) {}
    public func removeSms(_ number: String) {}
    public func setLanguage(_ language: String) {}
    public let pushSubscription = PushSubscription()
    public final class PushSubscription: @unchecked Sendable {
        public var id: String? { nil }
        public var token: String? { nil }
        public private(set) var optedIn = false
        public func optIn() { optedIn = true }
        public func optOut() { optedIn = false }
    }
}
public final class OSNotifications: @unchecked Sendable {
    public var permission: Bool { false }
    public var canRequestPermission: Bool { true }
    public func requestPermission(_ block: ((Bool) -> Void)?) { block?(false) }
    public func requestPermission(_ block: ((Bool) -> Void)?, fallbackToSettings: Bool) { block?(false) }
    public func clearAll() {}
}
public final class OSDebug: @unchecked Sendable {
    public func setLogLevel(_ level: ONE_S_LOG_LEVEL) {}
    public func setAlertLevel(_ level: ONE_S_LOG_LEVEL) {}
}
public final class OSInAppMessages: @unchecked Sendable {
    public var paused = false
    public func addTrigger(_ key: String, withValue value: String) {}
    public func removeTrigger(_ key: String) {}
    public func clearTriggers() {}
}
public final class OSSession: @unchecked Sendable {
    public func addOutcome(_ name: String) {}
    public func addUniqueOutcome(_ name: String) {}
    public func addOutcome(_ name: String, _ value: NSNumber) {}
}
public final class OSLocation: @unchecked Sendable { public var isShared = false; public func requestPermission() {} }
public enum OneSignal {
    public static let User = OSUser(), Notifications = OSNotifications(), Debug = OSDebug(), InAppMessages = OSInAppMessages(), Session = OSSession(), Location = OSLocation()
    public static func initialize(_ appId: String, withLaunchOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) {}
    public static func login(_ externalId: String) {}
    public static func login(externalId: String, token: String?) {}
    public static func logout() {}
    public static func setConsentRequired(_ required: Bool) {}
    public static func setConsentGiven(_ granted: Bool) {}
}
