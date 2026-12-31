// The contacts an app saves, as Contacts' documentation has them (BancaRemota and Lentit, motu's ninth unseen batch).
import AppleStubs
import Contacts
import XCTest

final class ContactsTests: XCTestCase {
    override func tearDown() { Knobs.reset() }

    func testAContactIsSavedReadAndChanged() throws {
        Knobs.set(["permissions": ["contacts": "granted"]])
        let store = CNContactStore()
        XCTAssertEqual(CNContactStore.authorizationStatus(for: .contacts), .authorized)

        let ada = CNMutableContact()
        ada.givenName = "Ada"
        ada.familyName = "Lovelace"
        ada.phoneNumbers = [CNLabeledValue(label: CNLabelHome, value: CNPhoneNumber(stringValue: "0123"))]
        let request = CNSaveRequest()
        request.add(ada, toContainerWithIdentifier: nil)
        try store.execute(request)

        let keys = [CNContactGivenNameKey as CNKeyDescriptor, CNContactPhoneNumbersKey as CNKeyDescriptor, CNContactFormatter.descriptorForRequiredKeys(for: .fullName)]
        var found: [CNContact] = []
        try store.enumerateContacts(with: CNContactFetchRequest(keysToFetch: keys)) { contact, _ in found.append(contact) }
        XCTAssertEqual(found.count, 1)
        XCTAssertEqual(found.first?.phoneNumbers.first?.value.stringValue, "0123")
        XCTAssertEqual(found.first.flatMap { CNContactFormatter.string(from: $0, style: .fullName) }, "Ada Lovelace")

        let changed = try XCTUnwrap(found.first?.mutableCopy() as? CNMutableContact)
        XCTAssertEqual(changed.identifier, ada.identifier)
        changed.familyName = "King"
        XCTAssertEqual(found.first?.familyName, "Lovelace")
        let update = CNSaveRequest()
        update.update(changed)
        try store.execute(update)
        XCTAssertEqual(try store.unifiedContacts(matching: CNContact.predicateForContacts(matchingName: "king"), keysToFetch: keys).count, 1)

        let removal = CNSaveRequest()
        removal.delete(changed)
        try store.execute(removal)
        XCTAssertThrowsError(try store.unifiedContact(withIdentifier: ada.identifier, keysToFetch: keys))
    }

    func testWithoutPermissionNothingIsRead() {
        XCTAssertThrowsError(try CNContactStore().enumerateContacts(with: CNContactFetchRequest(keysToFetch: [])) { _, _ in })
    }
}
