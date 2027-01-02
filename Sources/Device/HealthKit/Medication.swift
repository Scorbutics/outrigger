// HealthKit's medications (iOS 26), by their public documentation: none is recorded here.
import Foundation

open class HKHealthConceptIdentifier: NSObject, @unchecked Sendable { public let domain: String; init(domain: String) { self.domain = domain } }
open class HKUserAnnotatedMedicationType: HKObjectType, @unchecked Sendable { open override var identifier: String { "HKDataTypeIdentifierUserAnnotatedMedicationConcept" } }
open class HKMedicationDoseEventType: HKSampleType, @unchecked Sendable { open override var identifier: String { "HKDataTypeIdentifierMedicationDoseEvent" } }

open class HKMedicationDoseEvent: HKSample, @unchecked Sendable {
    public enum LogStatus: Int, Sendable { case notInteracted = 1, notificationNotSent, snoozed, taken, skipped, notLogged }
    public enum ScheduleType: Int, Sendable { case asNeeded = 1, schedule }
    open var medicationDoseEventType: HKMedicationDoseEventType { HKObjectType.medicationDoseEventType() }
    open var scheduleType: ScheduleType { .asNeeded }
    open var medicationConceptIdentifier: HKHealthConceptIdentifier { HKHealthConceptIdentifier(domain: "medication") }
    open var scheduledDate: Date? { nil }
    open var scheduledDoseQuantity: Double? { nil }
    open var doseQuantity: Double? { nil }
    open var logStatus: LogStatus { .notInteracted }
    open var unit: HKUnit { .count() }
}

extension HKObjectType {
    public class func medicationDoseEventType() -> HKMedicationDoseEventType { HKMedicationDoseEventType() }
    public class func userAnnotatedMedicationType() -> HKUserAnnotatedMedicationType { HKUserAnnotatedMedicationType() }
}

/// An anchor is kept between two launches.
extension HKQueryAnchor: NSSecureCoding {}
