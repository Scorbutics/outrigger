// UIKit's glass (iOS 26), by its public documentation: the effect, and the corners a view can be given one by one.
import AppleStubs
import Foundation

@preconcurrency @MainActor open class UIGlassEffect: UIVisualEffect {
    public enum Style: Int, Sendable { case regular = 0, clear = 1 }
    public let style: Style
    open var isInteractive = false
    open var tintColor: UIColor?
    public init(style: Style = .regular) { self.style = style; super.init() }
}

@preconcurrency @MainActor open class UIGlassContainerEffect: UIVisualEffect {
    open var spacing: CGFloat = 0
}

public struct UICornerRadius: Hashable, Sendable, ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral {
    var value: CGFloat, isConcentric = false
    public static func fixed(_ radius: Double) -> Self { .init(value: radius) }
    public static func containerConcentric(minimum: Double? = nil) -> Self { .init(value: minimum ?? 0, isConcentric: true) }
    init(value: CGFloat, isConcentric: Bool = false) { self.value = value; self.isConcentric = isConcentric }
    public init(floatLiteral value: Double) { self.value = value }
    public init(integerLiteral value: Int) { self.value = CGFloat(value) }
}

public struct UICornerConfiguration: Hashable, Sendable {
    var topLeft, topRight, bottomLeft, bottomRight: UICornerRadius?
    var isCapsule = false
    public static func corners(radius: UICornerRadius) -> Self { .init(topLeft: radius, topRight: radius, bottomLeft: radius, bottomRight: radius) }
    public static func corners(topLeftRadius: UICornerRadius?, topRightRadius: UICornerRadius?, bottomLeftRadius: UICornerRadius?, bottomRightRadius: UICornerRadius?) -> Self { .init(topLeft: topLeftRadius, topRight: topRightRadius, bottomLeft: bottomLeftRadius, bottomRight: bottomRightRadius) }
    public static func uniformCorners(radius: UICornerRadius) -> Self { corners(radius: radius) }
    public static func uniformTopRadius(_ top: UICornerRadius, bottomLeftRadius: UICornerRadius? = nil, bottomRightRadius: UICornerRadius? = nil) -> Self { .init(topLeft: top, topRight: top, bottomLeft: bottomLeftRadius, bottomRight: bottomRightRadius) }
    public static func uniformBottomRadius(_ bottom: UICornerRadius, topLeftRadius: UICornerRadius? = nil, topRightRadius: UICornerRadius? = nil) -> Self { .init(topLeft: topLeftRadius, topRight: topRightRadius, bottomLeft: bottom, bottomRight: bottom) }
    public static func uniformEdges(topRadius: UICornerRadius, bottomRadius: UICornerRadius) -> Self { .init(topLeft: topRadius, topRight: topRadius, bottomLeft: bottomRadius, bottomRight: bottomRadius) }
    public static func capsule(maximumRadius: Double? = nil) -> Self { .init(isCapsule: true) }
}

extension UIView {
    /// The view's corners. Drawn with the largest of them all round.
    public var cornerConfiguration: UICornerConfiguration {
        get { _stubValues.stored("UIView.cornerConfiguration") as? UICornerConfiguration ?? UICornerConfiguration() }
        set {
            _stubValues.set("UIView.cornerConfiguration", newValue)
            let radii = [newValue.topLeft, newValue.topRight, newValue.bottomLeft, newValue.bottomRight].compactMap { $0?.value }
            layer.cornerRadius = newValue.isCapsule ? min(bounds.width, bounds.height) / 2 : radii.max() ?? 0
        }
    }
}

extension UITextField { public weak var pasteDelegate: (any UITextPasteDelegate)? { get { _stubValues.stored("UITextField.pasteDelegate") as? any UITextPasteDelegate } set { _stubValues.set("UITextField.pasteDelegate", newValue) } } }
extension UITextView { public weak var pasteDelegate: (any UITextPasteDelegate)? { get { _stubValues.stored("UITextView.pasteDelegate") as? any UITextPasteDelegate } set { _stubValues.set("UITextView.pasteDelegate", newValue) } } }
