// EventKit's stub, beyond its empty values (docs/proposals/ios-apple-stubs.md, kind B).
//
//   knobs  permissions.calendar and permissions.reminders ("granted", "writeOnly", "denied", "notDetermined"; absent: notDetermined)
//   keeps  the events, reminders and calendars an app saves, for as long as it runs; a device has one calendar and one list
//          of reminders to begin with, and says nothing of them without access
//   records  authorization asked, events and reminders saved and removed
import AppleStubs
import MotuCoreGraphics
import Foundation

enum Behaviour {
    private struct Kept { var items: [EKCalendarItem] = [], calendars: [EKCalendar] = [] }
    private static let lock = NSRecursiveLock()
    nonisolated(unsafe) private static var store: Kept?
    private static func with<T>(_ body: (inout Kept) -> T) -> T {
        lock.lock(); defer { lock.unlock() }
        if store == nil { store = Kept(calendars: [calendar("Calendar", .event, [0.11, 0.68, 0.97, 1]), calendar("Reminders", .reminder, [1, 0.58, 0, 1])]) }
        return body(&store!)
    }

    private static func calendar(_ title: String, _ type: EKEntityType, _ color: [CGFloat]) -> EKCalendar {
        let calendar = EKCalendar(), source = EKSource()
        source._stubValues.set("EKSource.title", "Default")
        source._stubValues.set("EKSource.sourceIdentifier", "motu.source.local")
        source._stubValues.set("EKSource.sourceType", EKSourceType.local)
        calendar._stubValues.set("EKCalendar.title", title)
        calendar._stubValues.set("EKCalendar.source", source as EKSource?)
        calendar._stubValues.set("EKCalendar.type", EKCalendarType.local)
        calendar._stubValues.set("EKCalendar.calendarIdentifier", "motu.calendar.\(type == .event ? "events" : "reminders")")
        calendar._stubValues.set("EKCalendar.allowsContentModifications", true)
        calendar._stubValues.set("EKCalendar.allowedEntityTypes", type == .event ? EKEntityMask.event : .reminder)
        calendar._stubValues.set("EKCalendar.cgColor", CGColor(red: color[0], green: color[1], blue: color[2], alpha: color[3]) as CGColor?)
        return calendar
    }

    private static func status(_ type: EKEntityType) -> EKAuthorizationStatus {
        switch Permission.state(type == .event ? "calendar" : "reminders") {
        case "granted": .fullAccess
        case "writeOnly": .writeOnly
        case "denied": .denied
        default: .notDetermined
        }
    }
    private static func asked(_ type: EKEntityType, writing: Bool = false) -> Bool {
        let status = status(type), granted = status == .fullAccess || writing && status == .writeOnly
        Witnesses.record("calendar", "Permission asked: \(granted ? "granted" : "not granted")")
        return granted
    }

    private static func first<T>(_ arguments: [Any], _ type: T.Type = T.self) -> T? { arguments.lazy.compactMap { $0 as? T }.first }
    private static func kind(_ item: EKCalendarItem) -> EKEntityType { item is EKReminder ? .reminder : .event }
    private static func calendars(_ type: EKEntityType) -> [EKCalendar] {
        guard status(type) == .fullAccess else { return [] }
        return with { $0.calendars }.filter { $0.allowedEntityTypes.contains(type == .event ? .event : .reminder) }
    }
    private static func items(_ type: EKEntityType) -> [EKCalendarItem] { status(type) == .fullAccess ? with { $0.items }.filter { kind($0) == type } : [] }
    private static func inside(_ item: EKCalendarItem, _ calendars: [EKCalendar]?) -> Bool {
        calendars.map { all in all.contains { $0.calendarIdentifier == item.calendar?.calendarIdentifier } } ?? true
    }

    /// An object's identifier, asked for whenever it is read: made once.
    private static func identify(_ values: StubValues?, _ key: String) -> Any? {
        if let values, values.stored(key) == nil { values.set(key, UUID().uuidString) }
        return nil
    }

    static func value(_ symbol: String, _ arguments: [Any]) -> Any? {
        switch symbol {
        case "EventKit.EKAuthorizationStatus.authorized": return EKAuthorizationStatus.fullAccess
        case "EventKit.EKEventStore.authorizationStatus(for:)": return status(first(arguments) ?? .event)
        case "EventKit.EKEventStore.requestFullAccessToEvents()": return asked(.event)
        case "EventKit.EKEventStore.requestWriteOnlyAccessToEvents()": return asked(.event, writing: true)
        case "EventKit.EKEventStore.requestFullAccessToReminders()": return asked(.reminder)
        case "EventKit.EKEventStore.requestAccess(to:)": return asked(first(arguments) ?? .event)
        case "EventKit.EKCalendarItem.calendarItemIdentifier": return identify((arguments.first as? EKCalendarItem)?._stubValues, "EKCalendarItem.calendarItemIdentifier")
        case "EventKit.EKCalendar.calendarIdentifier": return identify((arguments.first as? EKCalendar)?._stubValues, "EKCalendar.calendarIdentifier")
        case "EventKit.EKCalendarItem.hasAlarms": return (arguments.first as? EKCalendarItem)?.alarms?.isEmpty == false
        case "EventKit.EKCalendarItem.hasRecurrenceRules": return (arguments.first as? EKCalendarItem)?.recurrenceRules?.isEmpty == false
        case "EventKit.EKCalendarItem.hasNotes": return (arguments.first as? EKCalendarItem)?.notes?.isEmpty == false
        case "EventKit.EKEventStore.defaultCalendarForNewEvents":
            let status = status(.event)
            return status == .fullAccess || status == .writeOnly ? with { $0.calendars }.first { $0.allowedEntityTypes.contains(.event) } : nil
        case "EventKit.EKEventStore.defaultCalendarForNewReminders()": return calendars(.reminder).first
        case "EventKit.EKEventStore.calendars(for:)": return calendars(first(arguments) ?? .event)
        case "EventKit.EKEventStore.sources": return (calendars(.event) + calendars(.reminder)).first.flatMap { $0.source }.map { [$0] } ?? [EKSource]()
        case "EventKit.EKEventStore.calendar(withIdentifier:)":
            let id: String? = first(arguments)
            return (calendars(.event) + calendars(.reminder)).first { $0.calendarIdentifier == id }
        case "EventKit.EKEventStore.event(withIdentifier:)", "EventKit.EKEventStore.calendarItem(withIdentifier:)":
            let id: String? = first(arguments)
            return (items(.event) + (symbol.contains("calendarItem") ? items(.reminder) : [])).first { ($0 as? EKEvent)?.eventIdentifier == id || $0.calendarItemIdentifier == id }
        case "EventKit.EKEventStore.events(matching:)": return events(arguments)
        case "EventKit.EKEvent.compareStartDate(with:)":
            guard let a = (arguments.first as? EKEvent)?.startDate, let b = (arguments.last as? EKEvent)?.startDate else { return nil }
            return a.compare(b)
        case "EventKit.EKEventStore.predicateForEvents(withStart:end:calendars:)":
            let dates = arguments.compactMap { $0 as? Date }, within = calendarsGiven(arguments)
            guard dates.count == 2 else { return nil }
            return NSPredicate { item, _ in
                guard let event = item as? EKEvent, let start = event.startDate, let end = event.endDate else { return false }
                return start < dates[1] && end > dates[0] && inside(event, within)
            }
        case "EventKit.EKEventStore.predicateForReminders(in:)":
            let within = calendarsGiven(arguments)
            return NSPredicate { item, _ in (item as? EKReminder).map { inside($0, within) } ?? false }
        case "EventKit.EKEventStore.predicateForIncompleteReminders(withDueDateStarting:ending:calendars:)", "EventKit.EKEventStore.predicateForCompletedReminders(withCompletionDateStarting:ending:calendars:)":
            let completed = symbol.contains("Completed"), within = calendarsGiven(arguments)
            let from = Arguments.get(arguments, 1, Date.self), to = Arguments.get(arguments, 2, Date.self)
            return NSPredicate { item, _ in
                guard let reminder = item as? EKReminder, reminder.isCompleted == completed, inside(reminder, within) else { return false }
                let date = completed ? reminder.completionDate : reminder.dueDateComponents.flatMap { Calendar.current.date(from: $0) }
                if let from, date.map({ $0 < from }) ?? true { return false }
                if let to, date.map({ $0 > to }) ?? true { return false }
                return true
            }
        case "EventKit.EKEventStore.fetchReminders(matching:completion:)":
            let predicate: NSPredicate? = first(arguments), found = items(.reminder).compactMap { $0 as? EKReminder }.filter { predicate?.evaluate(with: $0) ?? true }
            if let done = Arguments.first(arguments, (([EKReminder]?) -> Void).self) { nonisolated(unsafe) let found = found; Callback.later { done(found) } }
            return NSObject()
        default: return nil
        }
    }

    private static func calendarsGiven(_ arguments: [Any]) -> [EKCalendar]? { arguments.last as? [EKCalendar] }
    private static func events(_ arguments: [Any]) -> [EKEvent] {
        let predicate: NSPredicate? = first(arguments)
        return items(.event).compactMap { $0 as? EKEvent }.filter { predicate?.evaluate(with: $0) ?? true }.sorted { ($0.startDate ?? .distantPast) < ($1.startDate ?? .distantPast) }
    }

    static func call(_ symbol: String, _ arguments: [Any]) {
        switch symbol {
        case "EventKit.EKEventStore.requestFullAccessToEvents(completion:)": answer(arguments, asked(.event))
        case "EventKit.EKEventStore.requestWriteOnlyAccessToEvents(completion:)": answer(arguments, asked(.event, writing: true))
        case "EventKit.EKEventStore.requestFullAccessToReminders(completion:)": answer(arguments, asked(.reminder))
        case "EventKit.EKEventStore.requestAccess(to:completion:)": answer(arguments, asked(first(arguments) ?? .event))
        case "EventKit.EKEventStore.save(_:span:)", "EventKit.EKEventStore.save(_:span:commit:)", "EventKit.EKEventStore.save(_:commit:)":
            guard let item: EKCalendarItem = first(arguments) else { return }
            let status = status(kind(item))
            guard status == .fullAccess || status == .writeOnly else { return }
            if let event = item as? EKEvent, event._stubValues.stored("EKEvent.eventIdentifier") == nil { event._stubValues.set("EKEvent.eventIdentifier", item.calendarItemIdentifier as String?) }
            with { kept in if !kept.items.contains(where: { $0 === item }) { kept.items.append(item) } }
            Witnesses.record("calendar", "save: \(item.title ?? "no title")")
        case "EventKit.EKEventStore.remove(_:span:)", "EventKit.EKEventStore.remove(_:span:commit:)", "EventKit.EKEventStore.remove(_:commit:)":
            guard let item: EKCalendarItem = first(arguments) else { return }
            with { kept in kept.items.removeAll { $0 === item } }
            Witnesses.record("calendar", "remove: \(item.title ?? "no title")")
        case "EventKit.EKCalendar.init(for:eventStore:)":
            guard let calendar = arguments.first as? EKCalendar, let type: EKEntityType = first(arguments) else { return }
            calendar._stubValues.set("EKCalendar.allowedEntityTypes", type == .event ? EKEntityMask.event : .reminder)
            calendar._stubValues.set("EKCalendar.allowsContentModifications", true)
        case "EventKit.EKEventStore.saveCalendar(_:commit:)":
            if let calendar: EKCalendar = first(arguments) { with { kept in if !kept.calendars.contains(where: { $0 === calendar }) { kept.calendars.append(calendar) } } }
        case "EventKit.EKEventStore.removeCalendar(_:commit:)":
            if let calendar: EKCalendar = first(arguments) { with { kept in kept.calendars.removeAll { $0 === calendar }; kept.items.removeAll { $0.calendar === calendar } } }
        case "EventKit.EKEventStore.enumerateEvents(matching:using:)":
            guard let block = Arguments.first(arguments, EKEventSearchCallback.self) else { return }
            var stop: ObjCBool = false
            for event in events(arguments) where !stop.boolValue { block(event, &stop) }
        case "EventKit.EKCalendarItem.addAlarm(_:)":
            if let item = arguments.first as? EKCalendarItem, let alarm: EKAlarm = first(arguments) { item.alarms = (item.alarms ?? []) + [alarm] }
        case "EventKit.EKCalendarItem.removeAlarm(_:)":
            if let item = arguments.first as? EKCalendarItem, let alarm: EKAlarm = first(arguments) { item.alarms = item.alarms?.filter { $0 !== alarm } }
        case "EventKit.EKCalendarItem.addRecurrenceRule(_:)":
            if let item = arguments.first as? EKCalendarItem, let rule: EKRecurrenceRule = first(arguments) { item.recurrenceRules = (item.recurrenceRules ?? []) + [rule] }
        default: break
        }
    }

    private static func answer(_ arguments: [Any], _ granted: Bool) {
        if let done = Arguments.first(arguments, EKEventStoreRequestAccessCompletionHandler.self) { Callback.later { done(granted, nil) } }
    }
}
