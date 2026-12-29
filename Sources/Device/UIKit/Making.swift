// A view made from a type only known as the app runs (`T()`, `Self()`, `Cell.init`). On iOS every class of UIKit's is
// Objective-C's, whose `init` any class answers; Swift alone asks for a `required` one, which each subclass of an app
// would then have to write. A protocol's own initializer is allowed on any type, and it allocates the class it is asked for.
import Foundation

@preconcurrency @MainActor public protocol _MotuMadeView { static func _motuMade(_ frame: CGRect) -> Any }
extension _MotuMadeView {
    public init() { self = Self._motuMade(.zero) as! Self }
    public init(frame: CGRect) { self = Self._motuMade(frame) as! Self }
}
@preconcurrency @MainActor public protocol _MotuMadeController { static func _motuMade() -> Any }
extension _MotuMadeController {
    public init() { self = Self._motuMade() as! Self }
}

extension UIView: _MotuMadeView {
    private static var asked = CGRect.zero
    /// Through `init(frame:)`, which a subclass overrides (one that has not stops the app, as on iOS).
    public convenience init(motuMade n: Int) { self.init(frame: Self.asked) }
    /// That initializer's own entry, which allocates whatever class it is called on.
    @_silgen_name("$s5UIKit6UIViewC8motuMadeACSi_tcfC") private class func allocated(_ n: Int) -> UIView
    public static func _motuMade(_ frame: CGRect) -> Any { asked = frame; return allocated(0) }
}
extension UIViewController: _MotuMadeController {
    public convenience init(motuMade n: Int) { self.init(nibName: nil, bundle: nil) }
    @_silgen_name("$s5UIKit16UIViewControllerC8motuMadeACSi_tcfC") private class func allocated(_ n: Int) -> UIViewController
    public static func _motuMade() -> Any { allocated(0) }
}
