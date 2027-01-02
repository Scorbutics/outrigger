// What an app writes of a tip: its rules, its options and its style, read as TipKit's builders read them. A TipView
// shows its tip once the app has configured tips, its rules hold and nothing has invalidated it. A popover's does not
// open, and nothing is kept from one launch to the next.
import Foundation
import SwiftUI
import UIKit

public protocol TipOption: Sendable {}

/// Tips' own settings, events and state.
public enum Tips {
    public struct ConfigurationOption: Sendable {
        fileprivate var isLimited: Bool?
        public static func displayFrequency(_ displayFrequency: DisplayFrequency) -> ConfigurationOption { ConfigurationOption(isLimited: displayFrequency.isLimited) }
        public static func datastoreLocation(_ location: DatastoreLocation) -> ConfigurationOption { ConfigurationOption() }
        public static func analyticsReporting(_ enabled: Bool) -> ConfigurationOption { ConfigurationOption() }
        public struct DisplayFrequency: Sendable {
            /// One tip at most in its time, which outlasts a launch.
            fileprivate var isLimited = true
            public static let immediate = DisplayFrequency(isLimited: false), hourly = DisplayFrequency(), daily = DisplayFrequency(), weekly = DisplayFrequency(), monthly = DisplayFrequency()
        }
        public struct DatastoreLocation: Sendable {
            public static let applicationDefault = DatastoreLocation()
            public static func groupContainer(identifier: String) -> DatastoreLocation { DatastoreLocation() }
            public static func url(_ url: URL) -> DatastoreLocation { DatastoreLocation() }
        }
    }
    public static func configure(_ options: [ConfigurationOption] = []) throws {
        TipStore.shared.change { $0.isConfigured = true; if let isLimited = options.lazy.compactMap(\.isLimited).last { $0.isLimited = isLimited } }
    }
    public static func resetDatastore() throws { TipStore.shared.change { $0.reasons = [:]; $0.donations = [:] } }
    public static func showAllTipsForTesting() { TipStore.shared.change { $0.forTesting = true } }
    public static func hideAllTipsForTesting() { TipStore.shared.change { $0.forTesting = false } }

    public enum Status: Hashable, Sendable { case pending, available, invalidated(InvalidationReason) }
    public enum InvalidationReason: Hashable, Codable, Sendable { case actionPerformed, displayCountExceeded, displayDurationExceeded, tipClosed }

    public struct EmptyDonation: Codable, Sendable { public init() {} }
    /// Something the app says happened.
    public struct Event<DonationInfo: Codable & Sendable>: Identifiable, Sendable {
        public let id: String
        public init(id: String) where DonationInfo == EmptyDonation { self.id = id }
        public init(id: String, donationValue: DonationInfo.Type = DonationInfo.self) { self.id = id }
        public var donations: [Donation] { TipStore.shared.read { $0.donations[id] as? [Donation] } ?? [] }
        public struct Donation: Sendable { public let date: Date; public let value: DonationInfo }
        private func add(_ value: DonationInfo) {
            TipStore.shared.change { $0.donations[id] = ($0.donations[id] as? [Donation] ?? []) + [Donation(date: Date(), value: value)] }
        }
        public func donate(_ value: DonationInfo) async { add(value) }
        public func sendDonation(_ value: DonationInfo, _ completion: (@Sendable () -> Void)? = nil) { add(value); completion?() }
        public func donate() async where DonationInfo == EmptyDonation { add(EmptyDonation()) }
        public func sendDonation(_ completion: (@Sendable () -> Void)? = nil) where DonationInfo == EmptyDonation { add(EmptyDonation()); completion?() }
    }

    public struct IgnoresDisplayFrequency: TipOption { public init(_ ignoresDisplayFrequency: Bool) {} }
    public struct MaxDisplayCount: TipOption { public init(_ maxDisplayCount: Int) {} }
    public struct MaxDisplayDuration: TipOption { public init(_ maxDisplayDuration: TimeInterval) {} }
}

/// A tip's view: a card with the tip's title and message and a button that closes it, and nothing while the tip is not to
/// be shown.
public struct TipView<Content: Tip>: View {
    private let tip: (any Tip)?, arrowEdge: Edge?, action: (Tips.Action) -> Void
    @ObservedObject private var changes = TipChanges.shared
    @Environment(\.tipStyle) private var style

    public init(_ tip: Content, arrowEdge: Edge? = nil, action: @escaping (Tips.Action) -> Void = { _ in }) { self.tip = tip; self.arrowEdge = arrowEdge; self.action = action }
    public init(_ tip: (any Tip)?, arrowEdge: Edge? = nil, action: @escaping (Tips.Action) -> Void = { _ in }) where Content == AnyTip { self.tip = tip; self.arrowEdge = arrowEdge; self.action = action }

    public var body: some View {
        if let tip, tip.shouldDisplay { card(tip) }
    }

    private func card(_ tip: any Tip) -> some View {
        Group {
            if let style { AnyView(style.look(TipViewStyleConfiguration(tip: tip))) } else { TipCard(tip: tip, action: action) }
        }
        .background(TipGround())
        .modifier(TipArrowed(edge: arrowEdge))
        .onAppear { TipStore.shared.change(tells: false) { $0.shown = $0.shown ?? tip.id } }
    }
}

/// As iOS lays it out (motu's recording of SwiftUITipKit, ios-apps run 53223790130): as wide as it may be, 72.3 tall with
/// a line of each; the title 13 and 13.8 in, the message 4 under it, the close button's 44 points at the end, 3 down.
/// WIP: an image's place and the actions' are not measured.
private struct TipCard: View {
    let tip: any Tip
    let action: (Tips.Action) -> Void
    @Environment(\.tipLook) private var look

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 13) {
                if let image = tip.image {
                    image.resizable().scaledToFit().frame(width: look.imageSize.width, height: look.imageSize.height).foregroundStyle(.tint)
                }
                VStack(alignment: .leading, spacing: 4) {
                    tip.title.font(.headline)
                    if let message = tip.message { message.font(.subheadline).foregroundStyle(.secondary) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(EdgeInsets(top: 13.8, leading: 13, bottom: 16.2, trailing: 44))
            ForEach(Array(tip.actions.enumerated()), id: \.offset) { _, item in
                Divider().padding(.leading, 13)
                Button { item.handler(); action(item) } label: { item.label().frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(Rectangle()) }
                    .padding(.horizontal, 13)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button { tip.invalidate(reason: .tipClosed) } label: {
                Image(systemName: "xmark").font(.system(size: 17, weight: .medium)).foregroundStyle(.tertiary)
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityLabel("Close").padding(.top, 3)
        }
    }
}

private struct TipGround: View {
    @Environment(\.tipLook) private var look
    var body: some View { RoundedRectangle(cornerRadius: look.cornerRadius, style: .continuous).fill(look.ground) }
}

/// The card with its arrow on the edge the app says: 13 out, 24 wide.
private struct TipArrowed: ViewModifier {
    let edge: Edge?
    @Environment(\.tipLook) private var look

    func body(content: Content) -> some View {
        switch edge {
        case nil: content
        case .top: VStack(spacing: 0) { arrow(24, 13); content }
        case .bottom: VStack(spacing: 0) { content; arrow(24, 13) }
        case .leading: HStack(spacing: 0) { arrow(13, 24); content }
        case .trailing: HStack(spacing: 0) { content; arrow(13, 24) }
        }
    }

    private func arrow(_ width: CGFloat, _ height: CGFloat) -> some View { TipArrow(edge: edge ?? .top).fill(look.ground).frame(width: width, height: height) }
}

private struct TipArrow: Shape {
    let edge: Edge
    func path(in r: CGRect) -> Path {
        let points: [CGPoint] = switch edge {
        case .top: [CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.midX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY)]
        case .bottom: [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.midX, y: r.maxY), CGPoint(x: r.maxX, y: r.minY)]
        case .leading: [CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.minX, y: r.midY), CGPoint(x: r.maxX, y: r.maxY)]
        case .trailing: [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.midY), CGPoint(x: r.minX, y: r.maxY)]
        }
        return Path { $0.addLines(points); $0.closeSubpath() }
    }
}

/// What the app says of its tips' looks.
private struct TipLook {
    var ground = AnyShapeStyle(Color(uiColor: .secondarySystemBackground)), cornerRadius: CGFloat = 13, imageSize = CGSize(width: 44, height: 44)
}
private struct TipStyle { let look: @MainActor (TipViewStyleConfiguration) -> any View }
private struct TipLookKey: EnvironmentKey { static var defaultValue: TipLook { TipLook() } }
private struct TipStyleKey: EnvironmentKey { static var defaultValue: TipStyle? { nil } }
extension EnvironmentValues {
    fileprivate var tipLook: TipLook { get { self[TipLookKey.self] } set { self[TipLookKey.self] = newValue } }
    fileprivate var tipStyle: TipStyle? { get { self[TipStyleKey.self] } set { self[TipStyleKey.self] = newValue } }
}

extension View {
    public func popoverTip(_ tip: (any Tip)?, arrowEdge: Edge? = nil, action: @escaping (Tips.Action) -> Void = { _ in }) -> some View { self }
    public func tipViewStyle(_ style: some TipViewStyle) -> some View {
        environment(\.tipStyle, style is MiniTipViewStyle ? nil : TipStyle { style.makeBody(configuration: $0) })
    }
    public func tipBackground(_ style: some ShapeStyle) -> some View { transformEnvironment(\.tipLook) { $0.ground = AnyShapeStyle(style) } }
    public func tipCornerRadius(_ cornerRadius: CGFloat, antialiased: Bool = true) -> some View { transformEnvironment(\.tipLook) { $0.cornerRadius = cornerRadius } }
    public func tipImageSize(_ size: CGSize) -> some View { transformEnvironment(\.tipLook) { $0.imageSize = size } }
}

public protocol Tip: Identifiable, Sendable {
    var id: String { get }
    var title: Text { get }
    var message: Text? { get }
    var image: Image? { get }
    @Tips.ActionBuilder var actions: [Self.Action] { get }
    @Tips.RuleBuilder var rules: [Self.Rule] { get }
    @Tips.OptionsBuilder var options: [any TipOption] { get }
    typealias Action = Tips.Action
    typealias Option = TipOption
    typealias Rule = Tips.Rule
    typealias Event = Tips.Event
    typealias IgnoresDisplayFrequency = Tips.IgnoresDisplayFrequency
    typealias MaxDisplayCount = Tips.MaxDisplayCount
    typealias MaxDisplayDuration = Tips.MaxDisplayDuration
}

@MainActor @preconcurrency public protocol TipViewStyle {
    typealias Configuration = TipViewStyleConfiguration
    associatedtype Body: View
    @ViewBuilder func makeBody(configuration: Self.Configuration) -> Self.Body
}

public struct TipViewStyleConfiguration: @unchecked Sendable {
    public let tip: any Tip
    public var title: Text? { tip.title }
    public var message: Text? { tip.message }
    public var image: Image? { tip.image }
    public var actions: [Tips.Action] { tip.actions }
}

public struct MiniTipViewStyle: TipViewStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { TipCard(tip: configuration.tip, action: { _ in }) }
}

extension Tips {
    /// A tip's own state: `@Parameter static var x = false`.
    @propertyWrapper public struct Parameter<Value: Codable & Sendable>: Identifiable, Sendable {
        public let id = UUID().uuidString
        public var wrappedValue: Value { didSet { TipStore.shared.change { _ in } } }
        public var projectedValue: Parameter<Value> { self }
        public init(wrappedValue: Value, _ options: ParameterOption...) { self.wrappedValue = wrappedValue }
    }
    public struct ParameterOption: Sendable { public static let transient = ParameterOption() }

    /// A condition a tip waits for.
    public struct Rule: Sendable {
        fileprivate let holds: Bool
        public init<Value>(_ parameter: Parameter<Value>, _ body: @escaping (Value) -> Bool) { holds = body(parameter.wrappedValue) }
        public init<Donation>(_ event: Event<Donation>, _ body: @escaping (Event<Donation>) -> Bool) { holds = body(event) }
    }

    @resultBuilder public struct RuleBuilder {
        public static func buildBlock(_ parts: [Rule]...) -> [Rule] { parts.flatMap(\.self) }
        public static func buildExpression(_ child: Rule) -> [Rule] { [child] }
        public static func buildExpression(_ child: [Rule]) -> [Rule] { child }
        public static func buildEither(first: [Rule]) -> [Rule] { first }
        public static func buildEither(second: [Rule]) -> [Rule] { second }
        public static func buildOptional(_ component: [Rule]?) -> [Rule] { component ?? [] }
    }

    @resultBuilder public struct OptionsBuilder {
        public static func buildBlock(_ parts: [any TipOption]...) -> [any TipOption] { parts.flatMap(\.self) }
        public static func buildExpression(_ option: any TipOption) -> [any TipOption] { [option] }
        public static func buildExpression(_ options: [any TipOption]) -> [any TipOption] { options }
        public static func buildEither(first: [any TipOption]) -> [any TipOption] { first }
        public static func buildEither(second: [any TipOption]) -> [any TipOption] { second }
        public static func buildOptional(_ component: [any TipOption]?) -> [any TipOption] { component ?? [] }
    }

    public struct Action: Identifiable, @unchecked Sendable {
        public let id: String, index: Int?, handler: () -> Void, label: @Sendable () -> Text
        public init(id: String? = nil, perform handler: @escaping () -> Void = {}, _ label: @escaping @Sendable () -> Text) { self.id = id ?? UUID().uuidString; index = nil; self.handler = handler; self.label = label }
        public init(id: String? = nil, title: some StringProtocol, perform handler: @escaping () -> Void = {}) { let title = String(title); self.init(id: id, perform: handler) { Text(title) } }
    }

    @resultBuilder public struct ActionBuilder {
        public static func buildBlock(_ parts: [Action]...) -> [Action] { parts.flatMap(\.self) }
        public static func buildExpression(_ element: Action) -> [Action] { [element] }
        public static func buildExpression(_ component: [Action]) -> [Action] { component }
        public static func buildArray(_ components: [[Action]]) -> [Action] { components.flatMap(\.self) }
        public static func buildEither(first component: [Action]) -> [Action] { component }
        public static func buildEither(second component: [Action]) -> [Action] { component }
        public static func buildOptional(_ component: [Action]?) -> [Action] { component ?? [] }
    }
}

extension Tip {
    public var id: String { "\(Self.self)" }
    public var message: Text? { nil }
    public var image: Image? { nil }
    public var actions: [Action] { [] }
    public var rules: [Rule] { [] }
    public var options: [any TipOption] { [] }
    public var status: Tips.Status { TipStore.shared.read { $0.reasons[id] }.map { .invalidated($0) } ?? (shouldDisplay ? .available : .pending) }
    public var shouldDisplay: Bool {
        let isDue: Bool? = TipStore.shared.read { store in
            if let forTesting = store.forTesting { return forTesting }
            guard store.isConfigured, store.reasons[id] == nil, !store.isLimited || store.shown == nil || store.shown == id else { return false }
            return nil
        }
        return isDue ?? rules.allSatisfy(\.holds)
    }
    public func invalidate(reason: Tips.InvalidationReason) { TipStore.shared.change { $0.reasons[id] = reason } }
}

/// What is known of an app's tips while it runs.
private final class TipStore: @unchecked Sendable {
    static let shared = TipStore()
    struct State {
        var isConfigured = false, isLimited = false, forTesting: Bool?
        var reasons: [String: Tips.InvalidationReason] = [:], donations: [String: Any] = [:]
        /// The first tip shown, which is the only one where the app limits how often one is.
        var shown: String?
    }
    private let lock = NSRecursiveLock()
    private var state = State()
    func read<T>(_ body: (State) -> T) -> T { lock.withLock { body(state) } }
    func change(tells: Bool = true, _ body: (inout State) -> Void) {
        lock.withLock { body(&state) }
        guard tells else { return }
        if Thread.isMainThread { MainActor.assumeIsolated { TipChanges.shared.objectWillChange.send() } } else { DispatchQueue.main.async { TipChanges.shared.objectWillChange.send() } }
    }
}
/// Tells the views of tips that something their tips wait for has changed.
@MainActor private final class TipChanges: ObservableObject { static let shared = TipChanges() }

/// A tip of any kind.
public struct AnyTip: Tip, @unchecked Sendable {
    private let tip: any Tip
    public init(_ tip: some Tip) { self.tip = tip }
    public init(erasing tip: some Tip) { self.tip = tip }
    public var id: String { tip.id }
    public var title: Text { tip.title }
    public var message: Text? { tip.message }
    public var image: Image? { tip.image }
    public var actions: [Tips.Action] { tip.actions }
    public var rules: [Tips.Rule] { tip.rules }
    public var options: [any TipOption] { tip.options }
}

// MARK: - In UIKit

/// A tip's own card, which is empty as TipView is.
@MainActor @preconcurrency public final class TipUIView: UIView {
    public var cornerRadius: CGFloat = 13, imageSize = CGSize(width: 44, height: 44), imageStyle: Color?, viewStyle: (any TipViewStyle)?
    public init(_ tip: any Tip, arrowEdge: Edge? = nil, actionHandler: @escaping (Tips.Action) -> Void = { _ in }) { super.init(frame: .zero) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
}
/// Its popover, for an app to present once its tip asks to be shown: none does.
@MainActor @preconcurrency public final class TipUIPopoverViewController: UIViewController {
    public var backgroundColor: UIColor?, imageSize = CGSize(width: 44, height: 44), imageStyle: Color?, viewStyle: (any TipViewStyle)?
    public init(_ tip: any Tip, sourceItem: any UIPopoverPresentationControllerSourceItem, actionHandler: @escaping (Tips.Action) -> Void = { _ in }) { super.init(nibName: nil, bundle: nil); modalPresentationStyle = .popover }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
}
