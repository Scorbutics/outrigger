import Foundation

// Moving a store from one model to another. The store kept here reads what it can of an older one by its names
// (CoreData.swift), so a move has nothing to do but be asked for: these are the names an app says it by.

public let NSManagedObjectValidationError = 1550
public let NSManagedObjectConstraintValidationError = 1551
public let NSValidationMultipleErrorsError = 1560
public let NSValidationMissingMandatoryPropertyError = 1570
public let NSValidationRelationshipLacksMinimumCountError = 1580
public let NSValidationRelationshipExceedsMaximumCountError = 1590
public let NSValidationRelationshipDeniedDeleteError = 1600
public let NSValidationNumberTooLargeError = 1610
public let NSValidationNumberTooSmallError = 1620
public let NSValidationDateTooLateError = 1630
public let NSValidationDateTooSoonError = 1640
public let NSValidationInvalidDateError = 1650
public let NSValidationStringTooLongError = 1660
public let NSValidationStringTooShortError = 1670
public let NSValidationStringPatternMatchingError = 1680
public let NSValidationInvalidURIError = 1690

public enum NSEntityMappingType: UInt, Sendable { case undefinedEntityMappingType, customEntityMappingType, addEntityMappingType, removeEntityMappingType, copyEntityMappingType, transformEntityMappingType }

open class NSPropertyMapping: NSObject {
    open var name: String?
    open var valueExpression: Any?
    open var userInfo: [AnyHashable: Any]?
}

open class NSEntityMapping: NSObject {
    open var name: String! = ""
    open var mappingType: NSEntityMappingType = .undefinedEntityMappingType
    open var sourceEntityName: String?
    open var destinationEntityName: String?
    open var attributeMappings: [NSPropertyMapping]?
    open var relationshipMappings: [NSPropertyMapping]?
    open var userInfo: [AnyHashable: Any]?
    open var entityMigrationPolicyClassName: String?
}

/// What becomes of each object, where an app has its own word on it: never asked for one here.
open class NSEntityMigrationPolicy: NSObject {
    public override init() { super.init() }
    open func begin(_ mapping: NSEntityMapping, with manager: NSMigrationManager) throws {}
    open func createDestinationInstances(forSource source: NSManagedObject, in mapping: NSEntityMapping, manager: NSMigrationManager) throws {}
    open func endInstanceCreation(forMapping mapping: NSEntityMapping, manager: NSMigrationManager) throws {}
    open func createRelationships(forDestination destination: NSManagedObject, in mapping: NSEntityMapping, manager: NSMigrationManager) throws {}
    open func endRelationshipCreation(forMapping mapping: NSEntityMapping, manager: NSMigrationManager) throws {}
    open func performCustomValidation(forMapping mapping: NSEntityMapping, manager: NSMigrationManager) throws {}
    open func end(_ mapping: NSEntityMapping, manager: NSMigrationManager) throws {}
}

open class NSMappingModel: NSObject {
    open var entityMappings: [NSEntityMapping]! = []
    public override init() { super.init() }
    /// No compiled one is read here.
    public init?(from bundles: [Bundle]?, forSourceModel source: NSManagedObjectModel?, destinationModel destination: NSManagedObjectModel?) { return nil }
    public init?(contentsOf url: URL?) { return nil }
    open class func inferredMappingModel(forSourceModel source: NSManagedObjectModel, destinationModel destination: NSManagedObjectModel) throws -> NSMappingModel { NSMappingModel() }
}

open class NSMigrationManager: NSObject {
    public let sourceModel: NSManagedObjectModel
    public let destinationModel: NSManagedObjectModel
    open var usesStoreSpecificMigrationManager = true
    open private(set) var mappingModel = NSMappingModel()
    open private(set) var sourceContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
    open private(set) var destinationContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
    open private(set) var migrationProgress: Float = 0
    open var userInfo: [AnyHashable: Any]?

    public init(sourceModel: NSManagedObjectModel, destinationModel: NSManagedObjectModel) {
        self.sourceModel = sourceModel; self.destinationModel = destinationModel
        super.init()
    }

    /// The store as it is, at its new place.
    open func migrateStore(from source: URL, sourceType: String, options: [AnyHashable: Any]? = nil, with mapping: NSMappingModel?, toDestinationURL destination: URL, destinationType: String, destinationOptions: [AnyHashable: Any]? = nil) throws {
        if let mapping { mappingModel = mapping }
        if source != destination {
            if FileManager.default.fileExists(atPath: destination.path) { try FileManager.default.removeItem(at: destination) }
            try FileManager.default.copyItem(at: source, to: destination)
        }
        migrationProgress = 1
    }
    open func cancelMigrationWithError(_ error: any Error) {}
    open func associate(sourceInstance: NSManagedObject, withDestinationInstance destination: NSManagedObject, for mapping: NSEntityMapping) {}
    open func destinationInstances(forEntityMappingName name: String, sourceInstances: [NSManagedObject]?) -> [NSManagedObject] { [] }
    open func sourceInstances(forEntityMappingName name: String, destinationInstances: [NSManagedObject]?) -> [NSManagedObject] { [] }
}

extension NSManagedObjectModel {
    /// (One version of a model is kept here: what a store was made with is it.)
    public class func mergedModel(from bundles: [Bundle]?, forStoreMetadata metadata: [String: Any]) -> NSManagedObjectModel? { mergedModel(from: bundles) }
}
