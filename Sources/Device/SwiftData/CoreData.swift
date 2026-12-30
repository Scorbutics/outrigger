// SwiftData's models told to Core Data, which an app does to make its CloudKit container's schema.
import CoreData
import Foundation

extension NSManagedObjectModel {
    /// An entity of each type, by its name: what each keeps is SwiftData's alone here.
    public static func makeManagedObjectModel(for types: [any PersistentModel.Type], mergedWith model: NSManagedObjectModel? = nil) -> NSManagedObjectModel? {
        let made = NSManagedObjectModel()
        made.entities = (model?.entities ?? []) + types.map { type in
            let entity = NSEntityDescription()
            entity.name = String(describing: type)
            return entity
        }
        return made
    }
}
