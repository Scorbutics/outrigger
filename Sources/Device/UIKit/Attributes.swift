public import Foundation

// UIKit's attributes of an AttributedString, by name (`text.uiKit.font`, or `text.font = .systemFont(ofSize: 14)`, which
// is SwiftUI's font unless the value is a UIFont). SwiftUI's Text draws its own scope's alone, as on iOS.
extension AttributeDynamicLookup {
    @_disfavoredOverload public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<AttributeScopes.UIKitAttributes, T>) -> T { self[T.self] }
}
extension AttributeScopes {
    public var uiKit: UIKitAttributes { UIKitAttributes() }
}
extension AttributeScopes.UIKitAttributes: AttributeScope {
    public enum FontAttribute: AttributedStringKey { public typealias Value = UIFont; public static let name = "NSFont" }
    public enum ParagraphStyleAttribute: AttributedStringKey { public typealias Value = NSParagraphStyle; public static let name = "NSParagraphStyle" }
    public enum ForegroundColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSColor" }
    public enum BackgroundColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSBackgroundColor" }
    public enum StrokeColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSStrokeColor" }
    // (A key path names the attribute: none has a value of its own to read.)
    public var font: FontAttribute { fatalError("an attribute's key") }
    public var paragraphStyle: ParagraphStyleAttribute { fatalError("an attribute's key") }
    public var foregroundColor: ForegroundColorAttribute { fatalError("an attribute's key") }
    public var backgroundColor: BackgroundColorAttribute { fatalError("an attribute's key") }
    public var strokeColor: StrokeColorAttribute { fatalError("an attribute's key") }
    public var strokeWidth: StrokeWidthAttribute { fatalError("an attribute's key") }
    public var baselineOffset: BaselineOffsetAttribute { fatalError("an attribute's key") }
}
