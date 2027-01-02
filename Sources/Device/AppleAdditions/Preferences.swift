// Core Foundation's preferences: UserDefaults' own values, by their other name.
import Foundation

nonisolated(unsafe) public let kCFPreferencesCurrentApplication: CFString = "kCFPreferencesCurrentApplication"
nonisolated(unsafe) public let kCFPreferencesAnyHost: CFString = "kCFPreferencesAnyHost"
nonisolated(unsafe) public let kCFPreferencesCurrentHost: CFString = "kCFPreferencesCurrentHost"
nonisolated(unsafe) public let kCFPreferencesAnyUser: CFString = "kCFPreferencesAnyUser"
nonisolated(unsafe) public let kCFPreferencesCurrentUser: CFString = "kCFPreferencesCurrentUser"

nonisolated(unsafe) public let kCFPreferencesAnyApplication: CFString = "kCFPreferencesAnyApplication"

private func defaults(_ application: CFString) -> UserDefaults {
    let name = application as String
    return name == kCFPreferencesCurrentApplication as String || name == Bundle.main.bundleIdentifier ? .standard : UserDefaults(suiteName: name) ?? .standard
}
@_disfavoredOverload public func CFPreferencesCopyAppValue(_ key: CFString, _ applicationID: CFString) -> CFPropertyList? { defaults(applicationID).object(forKey: key as String) as CFPropertyList? }
@_disfavoredOverload public func CFPreferencesSetAppValue(_ key: CFString, _ value: CFPropertyList?, _ applicationID: CFString) {
    if let value { defaults(applicationID).set(value, forKey: key as String) } else { defaults(applicationID).removeObject(forKey: key as String) }
}
@discardableResult public func CFPreferencesAppSynchronize(_ applicationID: CFString) -> Bool { defaults(applicationID).synchronize() }
/// Whoever's and wherever: there is one user, on one device.
@_disfavoredOverload public func CFPreferencesCopyValue(_ key: CFString, _ applicationID: CFString, _ userName: CFString, _ hostName: CFString) -> CFPropertyList? {
    if applicationID as String == kCFPreferencesAnyApplication as String { return UserDefaults.standard.object(forKey: key as String) as CFPropertyList? }
    return CFPreferencesCopyAppValue(key, applicationID)
}
@_disfavoredOverload public func CFPreferencesSetValue(_ key: CFString, _ value: CFPropertyList?, _ applicationID: CFString, _ userName: CFString, _ hostName: CFString) { CFPreferencesSetAppValue(key, value, applicationID) }
