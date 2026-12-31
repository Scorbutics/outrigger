// Contacts' stub, beyond its empty values (docs/proposals/ios-apple-stubs.md, kind B).
//
//   knobs  permissions.contacts ("granted", "denied", "notDetermined"; absent: notDetermined)
//   keeps  the contacts an app saves, for as long as it runs: there are none to begin with
//   records  authorization asked, contacts saved
import AppleStubs
import Foundation

/// What an app asks of a contact, by name: its keys are texts, and so are the descriptors made for it.
extension String: CNKeyDescriptor {}
extension NSString: CNKeyDescriptor {}

extension CNContact: NSMutableCopying {
    public func mutableCopy(with zone: NSZone? = nil) -> Any { made(CNMutableContact(), "CNMutableContact") }
    func frozen() -> CNContact { made(CNContact(), "CNContact") }

    private func made<T: CNContact>(_ new: T, _ name: String) -> T {
        new._stubValues.take(_stubValues) { key in key.split(separator: ".").last.map { $0 == "identifier" || $0 == "id" ? "CNContact.\($0)" : "\(name).\($0)" } }
        new._stubValues.set("CNContact.identifier", identifier)
        return new
    }
}

enum Behaviour {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var contacts: [CNContact] = []
    private static func with<T>(_ body: (inout [CNContact]) -> T) -> T { lock.lock(); defer { lock.unlock() }; return body(&contacts) }

    static var status: CNAuthorizationStatus {
        switch Permission.state("contacts") {
        case "granted": .authorized
        case "denied": .denied
        default: .notDetermined
        }
    }

    private static func name(_ contact: CNContact) -> String? {
        let parts = [contact.namePrefix, contact.givenName, contact.middleName, contact.familyName, contact.nameSuffix].filter { !$0.isEmpty }
        if parts.isEmpty { return contact.organizationName.isEmpty ? nil : contact.organizationName }
        return parts.joined(separator: " ")
    }

    private static func ordered(_ all: [CNContact], _ order: CNContactSortOrder) -> [CNContact] {
        switch order {
        case .givenName: all.sorted { ($0.givenName, $0.familyName) < ($1.givenName, $1.familyName) }
        case .familyName: all.sorted { ($0.familyName, $0.givenName) < ($1.familyName, $1.givenName) }
        default: all
        }
    }

    static func value(_ symbol: String, _ arguments: [Any]) -> Any? {
        switch symbol {
        case "Contacts.CNContactStore.authorizationStatus(for:)": return status
        case "Contacts.CNContactStore.requestAccess(for:)":
            Witnesses.record("contacts", "Permission asked: \(status == .authorized ? "granted" : "not granted")")
            return status == .authorized
        case "Contacts.CNContact.identifier":
            // Asked for whenever it is read: made once.
            guard let values = (arguments.first as? CNContact)?._stubValues, values.stored("CNContact.identifier") == nil else { return nil }
            values.set("CNContact.identifier", UUID().uuidString)
            return nil
        case "Contacts.CNContact.isKeyAvailable(_:)", "Contacts.CNContact.areKeysAvailable(_:)": return true
        case "Contacts.CNContactFormatter.string(from:style:)", "Contacts.CNContactFormatter.string(from:)":
            return arguments.lazy.compactMap { $0 as? CNContact }.first.flatMap(name)
        case "Contacts.CNContactFormatter.delimiter(for:)": return " "
        case "Contacts.CNContact.predicateForContacts(matchingName:)":
            let text = (arguments.first as? String ?? "").lowercased()
            return NSPredicate { contact, _ in (contact as? CNContact).flatMap(name)?.lowercased().contains(text) ?? false }
        case "Contacts.CNContact.predicateForContacts(withIdentifiers:)":
            let ids = Set(arguments.first as? [String] ?? [])
            return NSPredicate { contact, _ in (contact as? CNContact).map { ids.contains($0.identifier) } ?? false }
        case "Contacts.CNContactStore.unifiedContacts(matching:keysToFetch:)":
            guard status == .authorized else { return CNError(.authorizationDenied) }
            let predicate = arguments.lazy.compactMap { $0 as? NSPredicate }.first
            return with { $0 }.filter { predicate?.evaluate(with: $0) ?? true }.map { $0.frozen() }
        case "Contacts.CNContactStore.unifiedContact(withIdentifier:keysToFetch:)":
            guard status == .authorized else { return CNError(.authorizationDenied) }
            let id = arguments.lazy.compactMap { $0 as? String }.first
            return with { $0 }.first { $0.identifier == id }?.frozen() ?? CNError(.recordDoesNotExist)
        default:
            // A descriptor of what a formatter reads: its own name is one.
            return symbol.contains("escriptorFor") ? symbol : nil
        }
    }

    static func call(_ symbol: String, _ arguments: [Any]) {
        switch symbol {
        case "Contacts.CNContactStore.requestAccess(for:completionHandler:)":
            let granted = status == .authorized
            Witnesses.record("contacts", "Permission asked: \(granted ? "granted" : "not granted")")
            if let done = Arguments.first(arguments, ((Bool, (any Error)?) -> Void).self) { Callback.later { done(granted, granted ? nil : CNError(.authorizationDenied)) } }
        case "Contacts.CNSaveRequest.add(_:toContainerWithIdentifier:)": keep(arguments, "add")
        case "Contacts.CNSaveRequest.update(_:)": keep(arguments, "update")
        case "Contacts.CNSaveRequest.delete(_:)": keep(arguments, "delete")
        case "Contacts.CNContactStore.execute(_:)":
            guard status == .authorized, let request = arguments.lazy.compactMap({ $0 as? CNSaveRequest }).first else { return }
            for (what, contact) in request._stubValues.stored("motu.changes") as? [(String, CNContact)] ?? [] {
                with { all in
                    all.removeAll { $0.identifier == contact.identifier }
                    if what != "delete" { all.append(contact.frozen()) }
                }
                Witnesses.record("contacts", "\(what): \(name(contact) ?? "no name")")
            }
        default: break
        }
    }

    private static func keep(_ arguments: [Any], _ what: String) {
        guard let request = arguments.first as? CNSaveRequest, let contact = arguments.dropFirst().lazy.compactMap({ $0 as? CNContact }).first else { return }
        request._stubValues.set("motu.changes", (request._stubValues.stored("motu.changes") as? [(String, CNContact)] ?? []) + [(what, contact)])
    }

    /// The contacts an enumeration goes through, in its order.
    static func enumerated(_ request: CNContactFetchRequest) throws -> [CNContact] {
        guard status == .authorized else { throw CNError(.authorizationDenied) }
        return ordered(with { $0 }.filter { request.predicate?.evaluate(with: $0) ?? true }, request.sortOrder).map { $0.frozen() }
    }
}

/// The keys an app asks a contact for: the names Contacts has for them, and descriptors made of several.
public protocol CNKeyDescriptor {}

extension CNContactStore {
    public func enumerateContacts(with fetchRequest: CNContactFetchRequest, usingBlock block: (CNContact, UnsafeMutablePointer<ObjCBool>) -> Void) throws {
        var stop: ObjCBool = false
        for contact in try Behaviour.enumerated(fetchRequest) where !stop.boolValue { block(contact, &stop) }
    }
}
