public import Foundation

// UIKit's attributes of an AttributedString, by name (`text.uiKit.font`, or `text.font = .systemFont(ofSize: 14)`, which
// is SwiftUI's font unless the value is a UIFont). SwiftUI's Text draws its own scope's alone, as on iOS.
extension AttributeDynamicLookup {
    @_disfavoredOverload public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<AttributeScopes.UIKitAttributes, T>) -> T { self[T.self] }
}
extension AttributeScopes {
    /// (A scope's type: `container.uiKit.font`, `including: \.uiKit`.)
    public var uiKit: UIKitAttributes.Type { UIKitAttributes.self }
}
/// The line's kind in the low byte, its pattern in the next, as attributed strings keep it (a number).
public struct NSUnderlineStyle: OptionSet, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let single = NSUnderlineStyle(rawValue: 0x01)
    public static let thick = NSUnderlineStyle(rawValue: 0x02)
    public static let double = NSUnderlineStyle(rawValue: 0x09)
    public static let patternDot = NSUnderlineStyle(rawValue: 0x0100)
    public static let patternDash = NSUnderlineStyle(rawValue: 0x0200)
    public static let patternDashDot = NSUnderlineStyle(rawValue: 0x0300)
    public static let patternDashDotDot = NSUnderlineStyle(rawValue: 0x0400)
    public static let byWord = NSUnderlineStyle(rawValue: 0x8000)
}
extension AttributeScopes.UIKitAttributes: AttributeScope {
    public enum FontAttribute: AttributedStringKey { public typealias Value = UIFont; public static let name = "NSFont" }
    public enum ParagraphStyleAttribute: AttributedStringKey { public typealias Value = NSParagraphStyle; public static let name = "NSParagraphStyle" }
    public enum ForegroundColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSColor" }
    public enum BackgroundColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSBackgroundColor" }
    public enum StrokeColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSStrokeColor" }
    public enum StrikethroughStyleAttribute: AttributedStringKey { public typealias Value = NSUnderlineStyle; public static let name = "NSStrikethrough" }
    public enum UnderlineStyleAttribute: AttributedStringKey { public typealias Value = NSUnderlineStyle; public static let name = "NSUnderline" }
    public enum StrikethroughColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSStrikethroughColor" }
    public enum UnderlineColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSUnderlineColor" }
    public enum ShadowAttribute: AttributedStringKey { public typealias Value = NSShadow; public static let name = "NSShadow" }
    public enum AttachmentAttribute: AttributedStringKey { public typealias Value = NSTextAttachment; public static let name = "NSAttachment" }
    // (A key path names the attribute: none has a value of its own to read.)
    public var font: FontAttribute { fatalError("an attribute's key") }
    public var paragraphStyle: ParagraphStyleAttribute { fatalError("an attribute's key") }
    public var foregroundColor: ForegroundColorAttribute { fatalError("an attribute's key") }
    public var backgroundColor: BackgroundColorAttribute { fatalError("an attribute's key") }
    public var strokeColor: StrokeColorAttribute { fatalError("an attribute's key") }
    public var strokeWidth: StrokeWidthAttribute { fatalError("an attribute's key") }
    public var baselineOffset: BaselineOffsetAttribute { fatalError("an attribute's key") }
    public var strikethroughStyle: StrikethroughStyleAttribute { fatalError("an attribute's key") }
    public var underlineStyle: UnderlineStyleAttribute { fatalError("an attribute's key") }
    public var strikethroughColor: StrikethroughColorAttribute { fatalError("an attribute's key") }
    public var underlineColor: UnderlineColorAttribute { fatalError("an attribute's key") }
    public var shadow: ShadowAttribute { fatalError("an attribute's key") }
    public var attachment: AttachmentAttribute { fatalError("an attribute's key") }
    public var ligature: LigatureAttribute { fatalError("an attribute's key") }
    public var kern: KernAttribute { fatalError("an attribute's key") }
    public var tracking: TrackingAttribute { fatalError("an attribute's key") }
    public var textEffect: TextEffectAttribute { fatalError("an attribute's key") }
    public var obliqueness: ObliquenessAttribute { fatalError("an attribute's key") }
    public var expansion: ExpansionAttribute { fatalError("an attribute's key") }
    public var textItemTag: TextItemTagAttribute { fatalError("an attribute's key") }
}
