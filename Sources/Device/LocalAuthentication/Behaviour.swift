// LocalAuthentication's stub, beyond its empty values: an iPhone with Face ID that nobody has set up, as a new Simulator
// is (motu's recording of Portefeuille, ios-apps run 53080463807: a phone whose lock is a face). Each question is answered,
// so a page behind a lock does not wait for ever; what the errors are is as Apple documents them.
//
//   knobs  localAuthentication.succeeds (Bool; absent: false): the face is known, and every question is answered yes
import AppleStubs
import Foundation

enum Behaviour {
    private static var succeeds: Bool { Knobs.value("localAuthentication.succeeds", default: false) }

    /// Why a policy cannot be had: no face, or for the phone's own lock no passcode.
    private static func refusal(_ policy: Any) -> LAError {
        LAError((policy as? LAPolicy) == .deviceOwnerAuthentication ? .passcodeNotSet : .touchIDNotEnrolled)
    }

    static func value(_ symbol: String, _ arguments: [Any]) -> Any? {
        switch symbol {
        case "LocalAuthentication.LAContext.canEvaluatePolicy(_:error:)":
            // Said once the question was asked, whatever its answer.
            (arguments[0] as? LAContext)?._stubValues.set("LAContext.biometryType", LABiometryType.faceID)
            if succeeds { return true }
            if let error = arguments[2] as? UnsafeMutablePointer<NSError?> {
                error.pointee = NSError(domain: "com.apple.LocalAuthentication", code: refusal(arguments[1]).code.rawValue)
            }
            return false
        case "LocalAuthentication.LAContext.evaluatePolicy(_:localizedReason:)":
            return succeeds ? true : refusal(arguments[1])
        case "LocalAuthentication.LAErrorDomain", "LocalAuthentication.kLAErrorDomain", "LocalAuthentication.LAError.errorDomain":
            return "com.apple.LocalAuthentication"
        default:
            guard symbol.hasPrefix("LocalAuthentication.LAError.") else { return nil }
            return code(String(symbol.split(separator: ".").last!))
        }
    }

    private static func code(_ name: String) -> LAError.Code? {
        switch name {
        case "authenticationFailed": .authenticationFailed
        case "userCancel": .userCancel
        case "userFallback": .userFallback
        case "systemCancel": .systemCancel
        case "passcodeNotSet": .passcodeNotSet
        case "touchIDNotAvailable", "biometryNotAvailable": .touchIDNotAvailable
        case "touchIDNotEnrolled", "biometryNotEnrolled": .touchIDNotEnrolled
        case "touchIDLockout", "biometryLockout": .touchIDLockout
        case "appCancel": .appCancel
        case "invalidContext": .invalidContext
        case "notInteractive": .notInteractive
        default: nil
        }
    }

    static func call(_ symbol: String, _ arguments: [Any]) {
        guard symbol == "LocalAuthentication.LAContext.evaluatePolicy(_:localizedReason:reply:)",
              let reply = arguments[3] as? @Sendable (Bool, (any Error)?) -> Void else { return }
        let error = succeeds ? nil : refusal(arguments[1])
        // Not on the caller's own turn, and on a queue of the framework's.
        DispatchQueue.global().async { reply(error == nil, error) }
    }
}
