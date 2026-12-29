// The records Core Data's container keeps in iCloud, which is signed out of here: it has none of any object.
import CoreData

extension NSPersistentCloudKitContainer {
    public func recordID(for managedObjectID: NSManagedObjectID) -> CKRecord.ID? { nil }
    public func recordIDs(for managedObjectIDs: [NSManagedObjectID]) -> [NSManagedObjectID: CKRecord.ID] { [:] }
    public func record(for managedObjectID: NSManagedObjectID) -> CKRecord? { nil }
    public func canUpdateRecord(forManagedObjectWith objectID: NSManagedObjectID) -> Bool { true }
    public func canDeleteRecord(forManagedObjectWith objectID: NSManagedObjectID) -> Bool { true }
}
