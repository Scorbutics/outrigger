// AlarmKit (iOS 26), by its public documentation: alarms and timers an app schedules, kept in memory. None rings here,
// and the person is taken to allow them when asked.
@_exported import ActivityKit
import AppIntents
import AppleAdditions
import Foundation
import SwiftUI

public protocol AlarmMetadata: Codable, Hashable, Sendable {}

public struct AlarmButton: Codable, Hashable, Sendable {
    public var text: LocalizedStringResource, textColor: Color, systemImageName: String
    public init(text: LocalizedStringResource, textColor: Color, systemImageName: String) { self.text = text; self.textColor = textColor; self.systemImageName = systemImageName }
    public static func == (a: Self, b: Self) -> Bool { a.text == b.text && a.textColor == b.textColor && a.systemImageName == b.systemImageName }
    public func hash(into hasher: inout Hasher) { hasher.combine(systemImageName); hasher.combine(textColor) }
    enum CodingKeys: String, CodingKey { case text, systemImageName }
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(text: try values.decode(LocalizedStringResource.self, forKey: .text), textColor: .white, systemImageName: try values.decode(String.self, forKey: .systemImageName))
    }
    public func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(text, forKey: .text); try values.encode(systemImageName, forKey: .systemImageName)
    }
    public static var openAppButton: AlarmButton { .init(text: "Open", textColor: .white, systemImageName: "arrow.up.forward.app") }
    public static var pauseButton: AlarmButton { .init(text: "Pause", textColor: .white, systemImageName: "pause.fill") }
    public static var resumeButton: AlarmButton { .init(text: "Resume", textColor: .white, systemImageName: "play.fill") }
    public static var stopButton: AlarmButton { .init(text: "Stop", textColor: .white, systemImageName: "stop.fill") }
}

public struct AlarmPresentation: Codable, Hashable, Sendable {
    public struct Alert: Codable, Hashable, Sendable {
        public enum SecondaryButtonBehavior: Codable, Hashable, Sendable { case countdown, custom }
        public var title: LocalizedStringResource, stopButton: AlarmButton, secondaryButton: AlarmButton?, secondaryButtonBehavior: SecondaryButtonBehavior?
        public init(title: LocalizedStringResource, stopButton: AlarmButton, secondaryButton: AlarmButton? = nil, secondaryButtonBehavior: SecondaryButtonBehavior? = nil) { self.title = title; self.stopButton = stopButton; self.secondaryButton = secondaryButton; self.secondaryButtonBehavior = secondaryButtonBehavior }
        /// The system's own stop button (iOS 26.1).
        public init(title: LocalizedStringResource, secondaryButton: AlarmButton? = nil, secondaryButtonBehavior: SecondaryButtonBehavior? = nil) { self.init(title: title, stopButton: .stopButton, secondaryButton: secondaryButton, secondaryButtonBehavior: secondaryButtonBehavior) }
        public func hash(into hasher: inout Hasher) { hasher.combine(stopButton); hasher.combine(secondaryButton) }
    }
    public struct Countdown: Codable, Hashable, Sendable {
        public var title: LocalizedStringResource, pauseButton: AlarmButton?
        public init(title: LocalizedStringResource, pauseButton: AlarmButton? = nil) { self.title = title; self.pauseButton = pauseButton }
        public func hash(into hasher: inout Hasher) { hasher.combine(pauseButton) }
    }
    public struct Paused: Codable, Hashable, Sendable {
        public var title: LocalizedStringResource, resumeButton: AlarmButton
        public init(title: LocalizedStringResource, resumeButton: AlarmButton) { self.title = title; self.resumeButton = resumeButton }
        public func hash(into hasher: inout Hasher) { hasher.combine(resumeButton) }
    }
    public var alert: Alert, countdown: Countdown?, paused: Paused?
    public init(alert: Alert, countdown: Countdown? = nil, paused: Paused? = nil) { self.alert = alert; self.countdown = countdown; self.paused = paused }
}

public struct AlarmPresentationState: Codable, Hashable, Sendable {
    public enum Mode: Codable, Hashable, Sendable {
        public struct Alert: Codable, Hashable, Sendable { public var time: Alarm.Schedule.Relative.Time; public init(time: Alarm.Schedule.Relative.Time) { self.time = time } }
        public struct Countdown: Codable, Hashable, Sendable {
            public var totalCountdownDuration: TimeInterval, previouslyElapsedDuration: TimeInterval, startDate: Date, fireDate: Date
            public init(totalCountdownDuration: TimeInterval, previouslyElapsedDuration: TimeInterval, startDate: Date, fireDate: Date) { self.totalCountdownDuration = totalCountdownDuration; self.previouslyElapsedDuration = previouslyElapsedDuration; self.startDate = startDate; self.fireDate = fireDate }
        }
        public struct Paused: Codable, Hashable, Sendable {
            public var totalCountdownDuration: TimeInterval, previouslyElapsedDuration: TimeInterval
            public init(totalCountdownDuration: TimeInterval, previouslyElapsedDuration: TimeInterval) { self.totalCountdownDuration = totalCountdownDuration; self.previouslyElapsedDuration = previouslyElapsedDuration }
        }
        case alert(Alert), countdown(Countdown), paused(Paused)
    }
    public var alarmID: Alarm.ID, mode: Mode
    public init(alarmID: Alarm.ID, mode: Mode) { self.alarmID = alarmID; self.mode = mode }
}

public struct AlarmAttributes<Metadata: AlarmMetadata>: ActivityAttributes, Sendable {
    public typealias ContentState = AlarmPresentationState
    public var presentation: AlarmPresentation, metadata: Metadata?, tintColor: Color
    public init(presentation: AlarmPresentation, metadata: Metadata? = nil, tintColor: Color) { self.presentation = presentation; self.metadata = metadata; self.tintColor = tintColor }
    enum CodingKeys: String, CodingKey { case presentation, metadata }
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(presentation: try values.decode(AlarmPresentation.self, forKey: .presentation), metadata: try values.decodeIfPresent(Metadata.self, forKey: .metadata), tintColor: .accentColor)
    }
    public func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(presentation, forKey: .presentation); try values.encodeIfPresent(metadata, forKey: .metadata)
    }
}

public struct Alarm: Identifiable, Codable, Hashable, Sendable {
    public typealias ID = UUID
    public enum State: Codable, Hashable, Sendable { case scheduled, countdown, paused, alerting }
    public enum Schedule: Codable, Hashable, Sendable {
        public struct Relative: Codable, Hashable, Sendable {
            public struct Time: Codable, Hashable, Sendable { public var hour: Int, minute: Int; public init(hour: Int, minute: Int) { self.hour = hour; self.minute = minute } }
            public enum Recurrence: Codable, Hashable, Sendable { case never, weekly([Locale.Weekday]) }
            public var time: Time, repeats: Recurrence
            public init(time: Time, repeats: Recurrence = .never) { self.time = time; self.repeats = repeats }
        }
        case fixed(Date), relative(Relative)
    }
    public struct CountdownDuration: Codable, Hashable, Sendable {
        public var preAlert: TimeInterval?, postAlert: TimeInterval?
        public init(preAlert: TimeInterval? = nil, postAlert: TimeInterval? = nil) { self.preAlert = preAlert; self.postAlert = postAlert }
    }
    public var id: UUID, schedule: Schedule?, countdownDuration: CountdownDuration?
    public internal(set) var state: State
}

public final class AlarmManager: @unchecked Sendable {
    public enum AuthorizationState: Codable, Hashable, Sendable { case notDetermined, denied, authorized }
    public enum AlarmError: Error, Hashable, Sendable { case maximumLimitReached }

    public struct AlarmConfiguration<Metadata: AlarmMetadata>: Sendable {
        public typealias Sound = AlertConfiguration.AlertSound
        public var countdownDuration: Alarm.CountdownDuration?, schedule: Alarm.Schedule?, attributes: AlarmAttributes<Metadata>
        public var stopIntent: (any LiveActivityIntent)?, secondaryIntent: (any LiveActivityIntent)?, sound: AlertConfiguration.AlertSound
        public init(countdownDuration: Alarm.CountdownDuration? = nil, schedule: Alarm.Schedule? = nil, attributes: AlarmAttributes<Metadata>, stopIntent: (any LiveActivityIntent)? = nil, secondaryIntent: (any LiveActivityIntent)? = nil, sound: AlertConfiguration.AlertSound = .default) {
            self.countdownDuration = countdownDuration; self.schedule = schedule; self.attributes = attributes; self.stopIntent = stopIntent; self.secondaryIntent = secondaryIntent; self.sound = sound
        }
        public static func timer(duration: TimeInterval, attributes: AlarmAttributes<Metadata>, stopIntent: (any LiveActivityIntent)? = nil, secondaryIntent: (any LiveActivityIntent)? = nil, sound: AlertConfiguration.AlertSound = .default) -> Self {
            .init(countdownDuration: .init(preAlert: duration), attributes: attributes, stopIntent: stopIntent, secondaryIntent: secondaryIntent, sound: sound)
        }
        public static func alarm(schedule: Alarm.Schedule?, attributes: AlarmAttributes<Metadata>, stopIntent: (any LiveActivityIntent)? = nil, secondaryIntent: (any LiveActivityIntent)? = nil, sound: AlertConfiguration.AlertSound = .default) -> Self {
            .init(schedule: schedule, attributes: attributes, stopIntent: stopIntent, secondaryIntent: secondaryIntent, sound: sound)
        }
    }

    /// What is told as it changes: what there is, then each change.
    public struct Updates<Element: Sendable>: AsyncSequence, Sendable {
        let stream: AsyncStream<Element>
        public struct AsyncIterator: AsyncIteratorProtocol { var base: AsyncStream<Element>.Iterator; public mutating func next() async -> Element? { await base.next() } }
        public func makeAsyncIterator() -> AsyncIterator { .init(base: stream.makeAsyncIterator()) }
    }

    public static let shared = AlarmManager()
    private let lock = NSLock()
    private var kept: [Alarm] = [], state = AuthorizationState.notDetermined
    private var alarmListeners: [UUID: AsyncStream<[Alarm]>.Continuation] = [:], stateListeners: [UUID: AsyncStream<AuthorizationState>.Continuation] = [:]

    public var authorizationState: AuthorizationState { lock.withLock { state } }
    public var alarms: [Alarm] { get throws { lock.withLock { kept } } }
    public var alarmUpdates: Updates<[Alarm]> {
        .init(stream: AsyncStream { continuation in
            let id = UUID()
            lock.withLock { alarmListeners[id] = continuation }
            continuation.onTermination = { [weak self] _ in self?.lock.withLock { _ = self?.alarmListeners.removeValue(forKey: id) } }
        })
    }
    public var authorizationUpdates: Updates<AuthorizationState> {
        .init(stream: AsyncStream { continuation in
            let id = UUID()
            lock.withLock { stateListeners[id] = continuation }
            continuation.onTermination = { [weak self] _ in self?.lock.withLock { _ = self?.stateListeners.removeValue(forKey: id) } }
        })
    }

    @discardableResult public func requestAuthorization() async throws -> AuthorizationState {
        let (said, listeners) = lock.withLock { () -> (Bool, [AsyncStream<AuthorizationState>.Continuation]) in defer { state = .authorized }; return (state != .authorized, Array(stateListeners.values)) }
        if said { for l in listeners { l.yield(.authorized) } }
        return .authorized
    }

    @discardableResult public func schedule<Metadata: AlarmMetadata>(id: Alarm.ID, configuration: AlarmConfiguration<Metadata>) async throws -> Alarm {
        let alarm = Alarm(id: id, schedule: configuration.schedule, countdownDuration: configuration.countdownDuration, state: configuration.schedule == nil && configuration.countdownDuration?.preAlert != nil ? .countdown : .scheduled)
        change { $0.removeAll { $0.id == id }; $0.append(alarm) }
        return alarm
    }
    public func cancel(id: Alarm.ID) throws { change { $0.removeAll { $0.id == id } } }
    /// One that comes back (each week) is kept for its next time.
    public func stop(id: Alarm.ID) throws {
        change { alarms in
            guard let at = alarms.firstIndex(where: { $0.id == id }) else { return }
            if case .relative(let relative)? = alarms[at].schedule, relative.repeats != .never { alarms[at].state = .scheduled } else { alarms.remove(at: at) }
        }
    }
    public func pause(id: Alarm.ID) throws { set(.paused, id) }
    public func resume(id: Alarm.ID) throws { set(.countdown, id) }
    public func countdown(id: Alarm.ID) throws { set(.countdown, id) }

    private func set(_ state: Alarm.State, _ id: Alarm.ID) { change { alarms in if let at = alarms.firstIndex(where: { $0.id == id }) { alarms[at].state = state } } }
    private func change(_ body: (inout [Alarm]) -> Void) {
        let (now, listeners) = lock.withLock { () -> ([Alarm], [AsyncStream<[Alarm]>.Continuation]) in body(&kept); return (kept, Array(alarmListeners.values)) }
        for l in listeners { l.yield(now) }
    }
}
