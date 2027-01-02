public import OpenSwiftUI

// What only Xcode or a menu bar shows: an app declares it, and nothing of it is on an iPhone's screen.

/// A view or a modifier in Xcode's own library.
public struct LibraryItem {
    public struct Category: Sendable {
        public static let effect = Self(), layout = Self(), control = Self(), other = Self()
    }
    public init<SnippetExpressionType>(_ snippet: @autoclosure @escaping () -> SnippetExpressionType, visible: Bool = true, title: String? = nil, category: Category = .other, matchingSignature: String? = nil) {}
}

@resultBuilder
public struct LibraryContentBuilder {
    public static func buildExpression(_ expression: LibraryItem) -> [LibraryItem] { [expression] }
    public static func buildBlock(_ items: [LibraryItem]...) -> [LibraryItem] { items.flatMap { $0 } }
}

@MainActor @preconcurrency
public protocol LibraryContentProvider {
    associatedtype ModifierContentBase = Any
    @LibraryContentBuilder var views: [LibraryItem] { get }
    @LibraryContentBuilder func modifiers(base: ModifierContentBase) -> [LibraryItem]
}

extension LibraryContentProvider {
    @LibraryContentBuilder public var views: [LibraryItem] { }
    @LibraryContentBuilder public func modifiers(base: ModifierContentBase) -> [LibraryItem] { }
}

/// The menus of a Mac's or an iPad keyboard's: none here.
public struct TextFormattingCommands: Commands {
    public init() {}
    public var body: some Commands { EmptyCommands() }
}
public struct TextEditingCommands: Commands {
    public init() {}
    public var body: some Commands { EmptyCommands() }
}
public struct SidebarCommands: Commands {
    public init() {}
    public var body: some Commands { EmptyCommands() }
}
public struct InspectorCommands: Commands {
    public init() {}
    public var body: some Commands { EmptyCommands() }
}
public struct ToolbarCommands: Commands {
    public init() {}
    public var body: some Commands { EmptyCommands() }
}


// MARK: - Formatting controls

/// Where the system offers bold, italic and the like: nowhere here.
public struct TextInputFormattingControlPlacement: Sendable {
    public struct Set: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let contextMenu = Self(rawValue: 1), inputAssistant = Self(rawValue: 2), all: Self = [.contextMenu, .inputAssistant], `default` = all
    }
}
extension View {
    nonisolated public func textInputFormattingControlVisibility(_ visibility: Visibility, for placement: TextInputFormattingControlPlacement.Set) -> some View { self }
}
