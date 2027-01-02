// WidgetKit's configurations as SwiftUI's protocol sees them, and what the generated file leaves out: the
// modifiers of a configuration, which change nothing here.
import AppIntents
import AppleAdditions
import Foundation
import SwiftUI

extension StaticConfiguration: PrimitiveWidgetConfiguration {}
extension IntentConfiguration: PrimitiveWidgetConfiguration {}
extension AppIntentConfiguration: PrimitiveWidgetConfiguration {}
extension ActivityConfiguration: PrimitiveWidgetConfiguration {}

extension WidgetConfiguration {
    public func configurationDisplayName(_ displayName: Text) -> some WidgetConfiguration { self }
    public func configurationDisplayName(_ displayNameKey: LocalizedStringKey) -> some WidgetConfiguration { self }
    @_disfavoredOverload public func configurationDisplayName<S: StringProtocol>(_ displayName: S) -> some WidgetConfiguration { self }
    public func description(_ description: Text) -> some WidgetConfiguration { self }
    public func description(_ descriptionKey: LocalizedStringKey) -> some WidgetConfiguration { self }
    @_disfavoredOverload public func description<S: StringProtocol>(_ description: S) -> some WidgetConfiguration { self }
    public func supportedFamilies(_ families: [WidgetFamily]) -> some WidgetConfiguration { self }
    public func contentMarginsDisabled() -> some WidgetConfiguration { self }
    public func containerBackgroundRemovable(_ isRemovable: Bool = true) -> some WidgetConfiguration { self }
    public func promptsForUserConfiguration() -> some WidgetConfiguration { self }
}

extension AccessoryWidgetBackground: View {}

// MARK: - The Dynamic Island, as an activity's configuration writes it

@resultBuilder public struct DynamicIslandExpandedContentBuilder {
    public static func buildPartialBlock<C: View>(first: DynamicIslandExpandedRegion<C>) -> DynamicIslandExpandedContent<some View> { DynamicIslandExpandedContent<EmptyView>() }
    public static func buildPartialBlock<C: View>(first: DynamicIslandExpandedContent<C>) -> DynamicIslandExpandedContent<some View> { first }
    public static func buildPartialBlock<A: View, C: View>(accumulated: DynamicIslandExpandedContent<A>, next: DynamicIslandExpandedRegion<C>) -> DynamicIslandExpandedContent<some View> { accumulated }
    public static func buildPartialBlock<A: View, C: View>(accumulated: DynamicIslandExpandedContent<A>, next: DynamicIslandExpandedContent<C>) -> DynamicIslandExpandedContent<some View> { accumulated }
    public static func buildIf<C: View>(_ content: DynamicIslandExpandedContent<C>?) -> DynamicIslandExpandedContent<C?> { DynamicIslandExpandedContent() }
    public static func buildEither<A: View, C: View>(first: DynamicIslandExpandedContent<A>) -> DynamicIslandExpandedContent<_ConditionalContent<A, C>> { DynamicIslandExpandedContent() }
    public static func buildEither<A: View, C: View>(second: DynamicIslandExpandedContent<C>) -> DynamicIslandExpandedContent<_ConditionalContent<A, C>> { DynamicIslandExpandedContent() }
}
extension DynamicIsland {
    public init<Expanded: View, CompactLeading: View, CompactTrailing: View, Minimal: View>(
        @DynamicIslandExpandedContentBuilder expanded: @escaping () -> DynamicIslandExpandedContent<Expanded>, @ViewBuilder compactLeading: @escaping () -> CompactLeading,
        @ViewBuilder compactTrailing: @escaping () -> CompactTrailing, @ViewBuilder minimal: @escaping () -> Minimal) { self.init() }
}

// MARK: - Controls

public struct StaticControlConfiguration<Content: ControlWidgetTemplate>: ControlWidgetConfiguration {
    public var body: Never { return fatalError() }
    public init(kind: String, @ControlWidgetTemplateBuilder content: @escaping () -> Content) {}
    public init<Provider: ControlValueProvider>(kind: String, provider: Provider, @ControlWidgetTemplateBuilder content: @escaping (Provider.Value) -> Content) {}
}
public struct AppIntentControlConfiguration<Configuration: ControlConfigurationIntent, Content: ControlWidgetTemplate>: ControlWidgetConfiguration {
    public var body: Never { return fatalError() }
    public init<Provider: AppIntentControlValueProvider>(kind: String, provider: Provider, @ControlWidgetTemplateBuilder content: @escaping (Provider.Value) -> Content) where Configuration == Provider.Configuration {}
    public init(kind: String, intent: Configuration.Type = Configuration.self, @ControlWidgetTemplateBuilder content: @escaping (Configuration) -> Content) {}
}
extension ControlWidgetConfiguration {
    public func displayName(_ displayName: LocalizedStringResource) -> some ControlWidgetConfiguration { self }
    public func description(_ description: LocalizedStringResource) -> some ControlWidgetConfiguration { self }
    public func promptsForUserConfiguration() -> some ControlWidgetConfiguration { self }
    public func pushHandler(_ pushHandlerType: any ControlPushHandler.Type) -> some ControlWidgetConfiguration { self }
}
extension ControlWidgetTemplate {
    public func tint(_ tint: Color?) -> some ControlWidgetTemplate { self }
    public func privacySensitive(_ sensitive: Bool = true) -> some ControlWidgetTemplate { self }
    public func disabled(_ disabled: Bool) -> some ControlWidgetTemplate { self }
}
public struct ControlWidgetToggleDefaultLabel: View { public var body: some View { EmptyView() } }
public struct ControlWidgetButtonDefaultActionLabel: View { public var body: some View { EmptyView() } }
public struct ControlWidgetToggle<Label: View, ValueLabel: View, Action>: ControlWidgetTemplate {
    public var body: Never { return fatalError() }
    public init(isOn: Bool, action: Action, @ViewBuilder label: @escaping () -> Label, @ViewBuilder valueLabel: @escaping (Bool) -> ValueLabel) where Action: SetValueIntent, Action.ValueType == Bool {}
    public init(isOn: Bool, action: Action, @ViewBuilder label: @escaping () -> Label) where ValueLabel == ControlWidgetToggleDefaultLabel, Action: SetValueIntent, Action.ValueType == Bool {}
}
extension ControlWidgetToggle where Label == Text {
    public init(_ titleKey: LocalizedStringKey, isOn: Bool, action: Action, @ViewBuilder valueLabel: @escaping (Bool) -> ValueLabel) where Action: SetValueIntent, Action.ValueType == Bool {}
    @_disfavoredOverload public init(_ title: some StringProtocol, isOn: Bool, action: Action, @ViewBuilder valueLabel: @escaping (Bool) -> ValueLabel) where Action: SetValueIntent, Action.ValueType == Bool {}
}
public struct ControlWidgetButton<Label: View, ActionLabel: View, Action>: ControlWidgetTemplate {
    public var body: Never { return fatalError() }
    public init(action: Action, @ViewBuilder label: @escaping () -> Label, @ViewBuilder actionLabel: @escaping (Bool) -> ActionLabel) where Action: AppIntent {}
    public init(action: Action, @ViewBuilder label: @escaping () -> Label) where ActionLabel == ControlWidgetButtonDefaultActionLabel, Action: AppIntent {}
}
extension ControlWidgetButton where Label == Text {
    public init(_ titleKey: LocalizedStringKey, action: Action, @ViewBuilder actionLabel: @escaping (Bool) -> ActionLabel) where Action: AppIntent {}
    @_disfavoredOverload public init(_ title: some StringProtocol, action: Action, @ViewBuilder actionLabel: @escaping (Bool) -> ActionLabel) where Action: AppIntent {}
}

extension WidgetPreviewContext: PreviewContext {}
