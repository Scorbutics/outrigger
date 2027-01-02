// UIKit's stub, beyond its empty values (docs/proposals/ios-apple-stubs.md, kind A): what the views motu
// draws (SwiftUI's UIKitHosting) hold, and UIKit's documented defaults for them.
//   UIImage(systemName:) / UIImage(named:) keep the name they were made from;
//   an image made from a file or data has that file's size, and gives a CGImage that stands for it, which
//   makes the same image again;
//   UIActivityIndicatorView animates from startAnimating() to stopAnimating(), and hides when stopped;
//   UILabel shows one line unless told otherwise;
//   a UIColor keeps what it was made from (components, a catalog name, a system colour's name, an alpha
//   applied after), which SwiftUI's Color(uiColor:) draws;
//   a view controller makes its view the first time it is asked for, then says viewDidLoad(); a view
//   keeps its superview and subviews, and its frame, bounds and centre agree; the screen is the
//   device's (DeviceScreen, which the renderer sets);
//   a text view is edited, with its delegate told (Responding.swift);
//   a view draws (Drawing.swift) and places its subviews by their constraints (Layout.swift), and says when
//   its frame changed to who observes it;
//   an app has a window, whose controllers present others (Presenting.swift);
//   the general pasteboard holds the clipboard knob (Android's name; absent: empty, as a fresh Simulator's),
//   and what the app copies, as a witness.
import AppleAdditions
import AppleStubs
import Foundation

/// An object kept without holding it: a superview, a parent, a view's controller.
public final class Weak<Object: AnyObject> {
    public private(set) weak var object: Object?
    init(_ object: Object?) { self.object = object }
}

extension UIView {
    /// The controller whose view this is, when UIKit made it for one (its `loadView` made none).
    public var motuController: UIViewController? { (_stubValues.stored("UIView.controller") as? Weak<UIViewController>)?.object }
}

/// The screen the app is on: an iPhone 16 Pro's, unless the renderer says otherwise.
public enum DeviceScreen {
    nonisolated(unsafe) public static var size = CGSize(width: 402, height: 874)
    nonisolated(unsafe) public static var scale: CGFloat = 3
    /// What the status bar and the home indicator keep clear: a window's own insets.
    nonisolated(unsafe) public static var safeArea = UIEdgeInsets()
}

/// The names iOS has a symbol for, which `UIImage(systemName:)` makes an image of: whoever draws them says.
public enum SymbolNames {
    nonisolated(unsafe) public static var exists: (String) -> Bool = { _ in true }
}

/// An app's own images by name, in its catalogs and beside them: whoever draws them says.
public enum NamedImages {
    nonisolated(unsafe) public static var exists: (String, Bundle?) -> Bool = { _, _ in true }
    nonisolated(unsafe) public static var size: (String, Bundle?) -> CGSize? = { _, _ in nil }
}

enum Behaviour {
    /// The views of the hierarchy, changed as UIKit changes it: a view has one superview at most.
    private static func insert(_ child: UIView, in parent: UIView, at place: ([UIView]) -> Int) {
        remove(child)
        var views = (parent._stubValues.stored("UIView.subviews") as? [UIView]) ?? []
        views.insert(child, at: min(max(0, place(views)), views.count))
        parent._stubValues.set("UIView.subviews", views)
        child._stubValues.set("UIView.superview", Weak(parent))
    }

    private static func remove(_ child: UIView) {
        guard let parent = superview(child) else { return }
        let views = (parent._stubValues.stored("UIView.subviews") as? [UIView]) ?? []
        parent._stubValues.set("UIView.subviews", views.filter { $0 !== child })
        child._stubValues.set("UIView.superview", Weak<UIView>(nil))
    }

    private static func superview(_ view: UIView) -> UIView? { (view._stubValues.stored("UIView.superview") as? Weak<UIView>)?.object }

    private static func leave(_ child: UIViewController) {
        guard let parent = (child._stubValues.stored("UIViewController.parent") as? Weak<UIViewController>)?.object else { return }
        let children = (parent._stubValues.stored("UIViewController.children") as? [UIViewController]) ?? []
        parent._stubValues.set("UIViewController.children", children.filter { $0 !== child })
        child._stubValues.set("UIViewController.parent", Weak<UIViewController>(nil))
    }

    /// Tells who observes the view's frame and bounds.
    private static func moved(_ view: UIView) {
        MainActor.assumeIsolated {
            KeyPathObservers.changed(view, "frame", to: view.frame)
            KeyPathObservers.changed(view, "bounds", to: view.bounds)
        }
    }

    /// Tells who observes the view, with a value of its own set.
    private static func scrolled(_ view: UIScrollView, _ key: String, _ value: Any) { MainActor.assumeIsolated { KeyPathObservers.changed(view, key, to: value) } }

    private static func rect(_ view: UIView, _ key: String) -> CGRect? { view._stubValues.stored(key) as? CGRect }
    /// Whether the argument at `index` is an optional that holds nothing (`to: nil`).
    private static func isNil(_ arguments: [Any], _ index: Int) -> Bool {
        guard index < arguments.count else { return true }
        let mirror = Mirror(reflecting: arguments[index])
        return mirror.displayStyle == .optional && mirror.children.isEmpty
    }
    /// The size a label's or a text view's text takes in what it is offered (nil: of a view of another kind).
    @MainActor private static func textSize(of view: UIView, in offered: CGSize) -> CGSize? {
        func size(_ text: NSAttributedString, _ font: UIFont, _ width: CGFloat) -> CGSize {
            let whole = text.mutableCopy() as! NSMutableAttributedString, all = NSRange(location: 0, length: text.length)
            whole.enumerateAttribute(.font, in: all) { own, range, _ in if own == nil { whole.addAttribute(.font, value: font, range: range) } }
            let room = CGSize(width: width > 0 ? width : .greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
            let size = whole.boundingRect(with: room, options: .usesLineFragmentOrigin, context: nil).size
            return CGSize(width: size.width.rounded(.up), height: size.height.rounded(.up))
        }
        if let label = view as? UILabel {
            guard let text = label.attributedText, text.length > 0 else { return .zero }
            return size(text, label.font ?? .systemFont(ofSize: 17), label.numberOfLines == 1 ? 0 : offered.width)
        }
        guard let field = view as? UITextView else { return nil }
        // Its text is inset, and each line a little more on both sides.
        let insets = field.textContainerInset, across = insets.left + insets.right + 2 * field.textContainer.lineFragmentPadding
        let font = field.font ?? .systemFont(ofSize: 12), text = field.attributedText ?? NSAttributedString(string: "")
        let own = size(text.length > 0 ? text : NSAttributedString(string: " "), font, offered.width > 0 ? max(1, offered.width - across) : 0)
        return CGSize(width: own.width + across, height: own.height + insets.top + insets.bottom)
    }

    static func value(_ symbol: String, _ arguments: [Any]) -> Any? {
        switch symbol {
        case "UIKit.UILabel.numberOfLines": return 1
        // A label with no text has no styled one; a text view has always one, empty if need be.
        case "UIKit.UILabel.attributedText", "UIKit.UITextField.attributedText":
            guard Thread.isMainThread else { return nil }
            return MainActor.assumeIsolated { ((arguments.first as? UILabel)?.text ?? (arguments.first as? UITextField)?.text).map(NSAttributedString.init(string:)) }
        case "UIKit.UITextView.attributedText":
            guard Thread.isMainThread else { return nil }
            return MainActor.assumeIsolated { NSAttributedString(string: (arguments.first as? UITextView)?.text ?? "") }
        // A date picker says now until it is set, a minute apart, and a countdown a minute.
        case "UIKit.UIDatePicker.date": return Date()
        case "UIKit.UIDatePicker.minuteInterval": return 1
        case "UIKit.UIDatePicker.countDownDuration": return TimeInterval(60)
        case "UIKit.UIDatePicker.datePickerMode": return UIDatePicker.Mode.dateAndTime
        case "UIKit.NSDataAsset.data": return Arguments.get(arguments, 0, NSDataAsset.self).flatMap { DataAsset.file($0.name)?.data }
        case "UIKit.NSDataAsset.typeIdentifier": return Arguments.get(arguments, 0, NSDataAsset.self).flatMap { DataAsset.file($0.name)?.type }
        case let key where key.hasPrefix("UIKit.NSAttributedString.Key."): return NSAttributedString.Key(rawValue: String(key.dropFirst("UIKit.NSAttributedString.Key.".count)))
        case "UIKit.NSTextContainer.lineFragmentPadding": return CGFloat(5)
        case "UIKit.UIView.sizeThatFits(_:)":
            guard Thread.isMainThread, let view = arguments.first as? UIView, let offered = Arguments.get(arguments, 1, CGSize.self) else { return nil }
            return MainActor.assumeIsolated { UIKitDrawing.hostedSize(view, offered) ?? textSize(of: view, in: offered) }
        case "UIKit.UIView.alpha": return CGFloat(1)
        // Made of its class's layerClass, the first time it is asked for. WIP: a layer class of the app's own cannot be
        // made from its name here, and is the framework's one it comes from.
        case "UIKit.UIView.layer":
            guard let view = arguments.first as? UIView, view._stubValues.stored("UIView.layer") == nil, Thread.isMainThread else { return nil }
            return MainActor.assumeIsolated {
                let layer = (type(of: view).layerClass as? any _StubMakeable.Type)?._stubMake() as? CALayer ?? CALayer()
                view._stubValues.set("UIView.layer", layer)
                layer._stubValues.set("CALayer.view", Weak(view))
                return layer
            }
        case "UIKit.UIView.layerClass": return CALayer.self
        case "UIKit.UIView.window":
            guard let view = arguments.first as? UIView, Thread.isMainThread else { return nil }
            return MainActor.assumeIsolated { superview(view)?.window }
        case "UIKit.UIView.superview": return Arguments.get(arguments, 0, UIView.self).flatMap(superview)
        case "UIKit.UIView.bounds":
            return Arguments.get(arguments, 0, UIView.self).flatMap { rect($0, "UIView.frame") }.map { CGRect(origin: .zero, size: $0.size) }
        case "UIKit.UIView.center":
            return Arguments.get(arguments, 0, UIView.self).flatMap { rect($0, "UIView.frame") }.map { CGPoint(x: $0.midX, y: $0.midY) }
        case "UIKit.UIView.frame":
            return arguments.first is UIWindow ? CGRect(origin: .zero, size: DeviceScreen.size) : nil
        case "UIKit.UIApplication.openSettingsURLString": return "app-settings:"
        case "UIKit.UIImage.cgImage":
            return Arguments.get(arguments, 0, UIImage.self)?._stubValues.stored("UIImage.named").flatMap { $0 as? String }.map { BitmapFile.image(named: $0) }
        case "UIKit.UIImage.size":
            guard let image = Arguments.get(arguments, 0, UIImage.self) else { return nil }
            guard let file = image.cgImage.flatMap(BitmapFile.of), file.width > 0 else {
                return (image._stubValues.stored("UIImage.named") as? String).flatMap { NamedImages.size($0, image._stubValues.stored("motu.bundle") as? Bundle) }
            }
            let scale = max(image.scale, 1)
            return CGSize(width: CGFloat(file.width) / scale, height: CGFloat(file.height) / scale)
        // An animated picture is still here: its first frame, its own animation known.
        case "UIKit.UIImage.animatedImage(with:duration:)":
            guard let frames = Arguments.get(arguments, 0, [UIImage].self), let first = frames.first else { return nil }
            first._stubValues.set("UIImage.images", frames as [UIImage]?)
            first._stubValues.set("UIImage.duration", Arguments.get(arguments, 1, TimeInterval.self) ?? 0)
            return first
        case "UIKit.UIImage.pngData()", "UIKit.UIImage.jpegData(compressionQuality:)":
            // The file it is, whichever of the two that is.
            guard let name = Arguments.get(arguments, 0, UIImage.self)?._stubValues.stored("UIImage.named") as? String, name.hasPrefix("/") else { return nil }
            return FileManager.default.contents(atPath: name)
        case "UIKit.UIImage.preparingForDisplay()", "UIKit.UIImage.byPreparingForDisplay()": return Arguments.get(arguments, 0, UIImage.self)
        case "UIKit.UIScreen.bounds": return CGRect(origin: .zero, size: DeviceScreen.size)
        case "UIKit.UIScreen.scale", "UIKit.UIScreen.nativeScale": return DeviceScreen.scale
        case "UIKit.UIScreen.nativeBounds":
            return CGRect(x: 0, y: 0, width: DeviceScreen.size.width * DeviceScreen.scale, height: DeviceScreen.size.height * DeviceScreen.scale)
        case "UIKit.UIViewController.parent":
            return (Arguments.get(arguments, 0, UIViewController.self)?._stubValues.stored("UIViewController.parent") as? Weak<UIViewController>)?.object
        case "UIKit.UIViewController.presentingViewController":
            return Arguments.get(arguments, 0, UIViewController.self).flatMap { controller in MainActor.assumeIsolated { UIKitWindow.presenting(controller) } }
        // What a controller to be presented is presented with: kept, for the app says there where a popover points.
        case "UIKit.UIViewController.presentationController", "UIKit.UIViewController.popoverPresentationController":
            guard let controller = Arguments.get(arguments, 0, UIViewController.self) else { return nil }
            return MainActor.assumeIsolated { UIKitWindow.presentation(of: controller, popover: symbol.hasSuffix("popoverPresentationController")) }
        case "UIKit.UIAdaptivePresentationControllerDelegate.presentationControllerShouldDismiss(_:)", "UIKit.UIPopoverPresentationControllerDelegate.popoverPresentationControllerShouldDismissPopover(_:)": return true
        case "UIKit.UIAdaptivePresentationControllerDelegate.adaptivePresentationStyle(for:)", "UIKit.UIAdaptivePresentationControllerDelegate.adaptivePresentationStyle(for:traitCollection:)": return UIModalPresentationStyle.automatic
        case "UIKit.UIPopoverPresentationController.permittedArrowDirections": return UIPopoverArrowDirection.any
        case "UIKit.UIPopoverPresentationController.sourceRect": return CGRect.null
        case "UIKit.UIViewController.viewIfLoaded":
            return Arguments.get(arguments, 0, UIViewController.self)?._stubValues.stored("UIViewController.view") as? UIView
        case "UIKit.UIViewController.view":
            guard let controller = Arguments.get(arguments, 0, UIViewController.self),
                  !(controller._stubValues.stored("UIViewController.view") is UIView) else { return nil }
            return MainActor.assumeIsolated {
                controller.loadView()
                if let own = controller._stubValues.stored("UIViewController.view") as? UIView {
                    own._stubValues.set("UIView.controller", Weak(controller))
                    controller.viewDidLoad()
                    return own
                }
                let made: UIView? = UIView()
                made!._stubValues.set("UIView.controller", Weak(controller))
                // The window's root fills it.
                if controller === UIKitWindow.root { made!._stubValues.set("UIView.frame", CGRect(origin: .zero, size: DeviceScreen.size)) }
                controller._stubValues.set("UIViewController.view", made)
                controller.viewDidLoad()
                return controller._stubValues.stored("UIViewController.view") as? UIView
            }
        // What an app puts on a blur is in a view of its own there, as large as the blur.
        case "UIKit.UIVisualEffectView.contentView":
            guard Thread.isMainThread, let view = arguments.first as? UIVisualEffectView else { return nil }
            return MainActor.assumeIsolated {
                let content = UIView(frame: view.bounds)
                content.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                insert(content, in: view) { _ in 0 }
                view._stubValues.set("UIVisualEffectView.contentView", content as UIView)
                return content
            }
        case "UIKit.UIView.isUserInteractionEnabled": return true
        // Who is asked next: a view's controller, else what it is in, up to the window; what SwiftUI holds is in the root's.
        case "UIKit.UIResponder.next":
            return MainActor.assumeIsolated { () -> UIResponder? in
                switch arguments.first {
                case let window as UIWindow: return window.windowScene ?? UIApplication.shared
                case let view as UIView:
                    if let controller = view.motuController { return controller }
                    return view.superview ?? UIKitWindow.root
                case let controller as UIViewController:
                    let window = UIApplication.shared.windows.first
                    if controller === UIKitWindow.root { return window }
                    return controller.viewIfLoaded?.superview ?? controller.parent ?? UIKitWindow.presenting(controller) ?? window
                case is UIScene: return UIApplication.shared
                case let app as UIApplication: return app.delegate as? UIResponder
                default: return nil
                }
            }
        case "UIKit.UIView.convert(_:to:)", "UIKit.UIView.convert(_:from:)", "UIKit.UIView.point(inside:with:)", "UIKit.UIView.hitTest(_:with:)", "UIKit.UIView.isDescendant(of:)", "UIKit.UIView.viewWithTag(_:)",
             "UIKit.UIScreen.coordinateSpace", "UIKit.UIScreen.fixedCoordinateSpace", "UIKit.UIWindowScene.coordinateSpace":
            return MainActor.assumeIsolated { UIKitGeometry.value(symbol.dropFirst("UIKit.".count), arguments) }
        case "UIKit.UIActivityIndicatorView.hidesWhenStopped": return true
        // There is a photo library to choose from, and no camera.
        case "UIKit.UIImagePickerController.isSourceTypeAvailable(_:)": return Arguments.get(arguments, 0, UIImagePickerController.SourceType.self) != .camera
        case "UIKit.UIApplication.canOpenURL(_:)":
            return Arguments.get(arguments, 1, URL.self).map { ["http", "https"].contains($0.scheme) } ?? false
        // The version the engine is measured against (oracle/).
        case "UIKit.UIDevice.systemName": return "iOS"
        case "UIKit.UIDevice.systemVersion": return "18.5"
        // iOS 16's answer to an app without the entitlement to the owner's name for it.
        case "UIKit.UIDevice.name", "UIKit.UIDevice.model", "UIKit.UIDevice.localizedModel": return "iPhone"
        // The recorded phone's screen (motu's Detect-Resolution-iOS, run 52649427181).
        case "UIKit.UITraitCollection.displayGamut": return UIDisplayGamut.P3
        case "UIKit.UIScreen.maximumFramesPerSecond": return 60
        // The text size is the default one, at which nothing is scaled.
        case "UIKit.UIFontMetrics.scaledValue(for:)", "UIKit.UIFontMetrics.scaledValue(for:compatibleWith:)":
            return Arguments.get(arguments, 1, CGFloat.self)
        case "UIKit.UIFontMetrics.scaledFont(for:)", "UIKit.UIFontMetrics.scaledFont(for:compatibleWith:)":
            return Arguments.get(arguments, 1, UIFont.self)
        case "UIKit.UIFontMetrics.scaledFont(for:maximumPointSize:)", "UIKit.UIFontMetrics.scaledFont(for:maximumPointSize:compatibleWith:)":
            guard let font = Arguments.get(arguments, 1, UIFont.self), let most = Arguments.get(arguments, 2, CGFloat.self) else { return nil }
            return font.pointSize > most ? font.withSize(most) : font
        case "UIKit.UIPasteboard.string":
            return Knobs.value("clipboard") as? String
        case "UIKit.UIColor.resolvedColor(with:)":
            guard let base = Arguments.get(arguments, 0, UIColor.self) else { return nil }
            guard let provider = base._stubValues.stored("UIColor.dynamic") as? (UITraitCollection) -> UIColor,
                  let traits = Arguments.get(arguments, 1, UITraitCollection.self) else { return base }
            return provider(traits)
        case "UIKit.UIColor.withAlphaComponent(_:)":
            guard let base = Arguments.get(arguments, 0, UIColor.self), let alpha = Arguments.get(arguments, 1, CGFloat.self) else { return nil }
            let color = UIColor()
            for key in ["UIColor.rgba", "UIColor.named", "UIColor.system", "UIColor.dynamic"] {
                if let v = base._stubValues.stored(key) { color._stubValues.set(key, v) }
            }
            color._stubValues.set("UIColor.alpha", Double(alpha))
            return color
        default:
            let name = symbol.dropFirst("UIKit.".count)
            if let value = UIKitResponding.value(name, arguments) { return value }
            if let value = UIKitDrawing.value(name, arguments) { return value }
            if name.contains("Anchor") || name.hasPrefix("NSLayout") || name.hasSuffix("Guide"), let value = UIKitLayout.value(name, arguments) { return value }
            // A notification's name, each its own (`UIResponder.keyboardWillShowNotification`).
            if symbol.hasSuffix("Notification"), arguments.isEmpty, let last = symbol.split(separator: ".").last {
                return NSNotification.Name("UI" + last.prefix(1).uppercased() + last.dropFirst())
            }
            // A class colour (UIColor.systemBlue, .label…): one that knows its name.
            if symbol.hasPrefix("UIKit.UIColor."), arguments.isEmpty {
                let color = UIColor()
                color._stubValues.set("UIColor.system", String(symbol.dropFirst("UIKit.UIColor.".count)))
                return color
            }
            return nil
        }
    }

    static func call(_ symbol: String, _ arguments: [Any]) {
        if symbol.hasPrefix("UIKit.UIControl."), Thread.isMainThread,
           MainActor.assumeIsolated({ UIKitControls.call(symbol.dropFirst("UIKit.UIControl.".count), arguments) }) != nil { return }
        switch symbol {
        case "UIKit.UIBlurEffect.init(style:)":
            guard let effect = arguments.first as? UIBlurEffect, let style = Arguments.get(arguments, 1, UIBlurEffect.Style.self) else { return }
            effect._stubValues.set("UIBlurEffect.style", style)
        case "UIKit.UIBarAppearance.configureWithOpaqueBackground()":
            guard let look = arguments.first as? UIBarAppearance else { return }
            look._stubValues.set("UIBarAppearance.backgroundColor", UIColor.systemBackground)
        case "UIKit.UIBarAppearance.configureWithTransparentBackground()":
            guard let look = arguments.first as? UIBarAppearance else { return }
            look._stubValues.set("UIBarAppearance.backgroundColor", UIColor.clear)
        case "UIKit.UIBarAppearance.configureWithDefaultBackground()":
            guard let look = arguments.first as? UIBarAppearance else { return }
            look._stubValues.set("UIBarAppearance.backgroundColor", nil as UIColor?)
        case "UIKit.UIPageViewController.setViewControllers(_:direction:animated:completion:)":
            // The page it is put on, as large as itself. A finger does not turn pages here.
            guard let pages = Arguments.get(arguments, 0, UIPageViewController.self) else { return }
            let shown = Arguments.get(arguments, 1, [UIViewController].self)
            let before = pages._stubValues.stored("UIPageViewController.viewControllers") as? [UIViewController] ?? []
            pages._stubValues.set("UIPageViewController.viewControllers", shown as [UIViewController]?)
            MainActor.assumeIsolated {
                for old in before where !(shown ?? []).contains(where: { $0 === old }) { old.view.removeFromSuperview(); old.removeFromParent() }
                for page in shown ?? [] where page.parent !== pages {
                    pages.addChild(page)
                    page.view.frame = pages.view.bounds
                    page.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                    pages.view.addSubview(page.view)
                    page.didMove(toParent: pages)
                }
            }
            Arguments.get(arguments, 4, ((Bool) -> Void).self)?(true)
        case "UIKit.UIApplication.open(_:options:completionHandler:)":
            if let url = Arguments.get(arguments, 1, URL.self) { Witnesses.record("open", "Opened \(url.absoluteString)") }
            if let done = Arguments.first(arguments, (@MainActor @Sendable (Bool) -> Void).self) { MainActor.assumeIsolated { done(true) } }
        case "UIKit.UIView.addSubview(_:)":
            if let parent = Arguments.get(arguments, 0, UIView.self), let child = Arguments.get(arguments, 1, UIView.self) { insert(child, in: parent) { $0.count } }
        case "UIKit.UIView.insertSubview(_:at:)":
            if let parent = Arguments.get(arguments, 0, UIView.self), let child = Arguments.get(arguments, 1, UIView.self), let index = Arguments.get(arguments, 2, Int.self) { insert(child, in: parent) { _ in index } }
        case "UIKit.UIView.insertSubview(_:belowSubview:)", "UIKit.UIView.insertSubview(_:aboveSubview:)":
            if let parent = Arguments.get(arguments, 0, UIView.self), let child = Arguments.get(arguments, 1, UIView.self), let sibling = Arguments.get(arguments, 2, UIView.self) {
                let above = symbol.contains("above") ? 1 : 0
                insert(child, in: parent) { views in views.firstIndex { $0 === sibling }.map { $0 + above } ?? views.count }
            }
        case "UIKit.UIView.bringSubviewToFront(_:)", "UIKit.UIView.sendSubviewToBack(_:)":
            if let parent = Arguments.get(arguments, 0, UIView.self), let child = Arguments.get(arguments, 1, UIView.self), superview(child) === parent {
                insert(child, in: parent) { symbol.contains("bring") ? $0.count : 0 }
            }
        case "UIKit.UIView.removeFromSuperview()":
            if let view = Arguments.get(arguments, 0, UIView.self) { remove(view) }
        // A label's or a text view's text is one, plain or styled: the last set is what it has.
        case "UIKit.UILabel.text=", "UIKit.UITextView.text=", "UIKit.UITextField.text=":
            if let view = Arguments.get(arguments, 0, UIView.self) { view._stubValues.clear(String(symbol.dropFirst(6).dropLast(5)) + "attributedText") }
        case "UIKit.UILabel.attributedText=", "UIKit.UITextView.attributedText=", "UIKit.UITextField.attributedText=":
            if let view = Arguments.get(arguments, 0, UIView.self) {
                view._stubValues.set(String(symbol.dropFirst(6).dropLast(15)) + "text", (arguments.last as? NSAttributedString)?.string)
            }
        case "UIKit.UIView.bounds=":
            if let view = Arguments.get(arguments, 0, UIView.self), let bounds = Arguments.get(arguments, 1, CGRect.self) {
                // About its centre, as UIKit resizes a view.
                let old = rect(view, "UIView.frame") ?? .zero
                view._stubValues.set("UIView.frame", CGRect(x: old.midX - bounds.width / 2, y: old.midY - bounds.height / 2, width: bounds.width, height: bounds.height))
                moved(view)
            }
        case "UIKit.UIScrollView.contentOffset=", "UIKit.UIScrollView.contentSize=", "UIKit.UIScrollView.contentInset=":
            if let view = Arguments.get(arguments, 0, UIScrollView.self), arguments.count > 1 { scrolled(view, String(symbol.dropFirst("UIKit.UIScrollView.".count).dropLast()), arguments[1]) }
        case "UIKit.UIView.frame=":
            if let view = Arguments.get(arguments, 0, UIView.self), let frame = Arguments.get(arguments, 1, CGRect.self) {
                if let bounds = rect(view, "UIView.bounds") { view._stubValues.set("UIView.bounds", CGRect(origin: bounds.origin, size: frame.size)) }
                if view._stubValues.stored("UIView.center") != nil { view._stubValues.set("UIView.center", CGPoint(x: frame.midX, y: frame.midY)) }
                moved(view)
            }
        case "UIKit.UIView.center=":
            if let view = Arguments.get(arguments, 0, UIView.self), let center = Arguments.get(arguments, 1, CGPoint.self) {
                let old = rect(view, "UIView.frame") ?? .zero
                view._stubValues.set("UIView.frame", CGRect(x: center.x - old.width / 2, y: center.y - old.height / 2, width: old.width, height: old.height))
            }
        case "UIKit.UIScrollView.setContentOffset(_:animated:)":
            if let view = Arguments.get(arguments, 0, UIScrollView.self), let offset = Arguments.get(arguments, 1, CGPoint.self) { view._stubValues.set("UIScrollView.contentOffset", offset) }
        case "UIKit.UIViewController.addChild(_:)":
            if let parent = Arguments.get(arguments, 0, UIViewController.self), let child = Arguments.get(arguments, 1, UIViewController.self) {
                leave(child)
                let children = (parent._stubValues.stored("UIViewController.children") as? [UIViewController]) ?? []
                parent._stubValues.set("UIViewController.children", children + [child])
                child._stubValues.set("UIViewController.parent", Weak(parent))
            }
        case "UIKit.UIViewController.present(_:animated:completion:)":
            if let controller = Arguments.get(arguments, 0, UIViewController.self), let shown = Arguments.get(arguments, 1, UIViewController.self) {
                let done = arguments[3] as? () -> Void
                MainActor.assumeIsolated { UIKitWindow.present(shown, over: controller, completion: done) }
            }
        case "UIKit.UIViewController.dismiss(animated:completion:)":
            if let controller = Arguments.get(arguments, 0, UIViewController.self) {
                let done = arguments[2] as? () -> Void
                MainActor.assumeIsolated { UIKitWindow.dismiss(controller, completion: done) }
            }
        case let key where key.hasPrefix("UIKit.UIAction.init("):
            if let action = arguments.first as? UIAction, let handler = arguments.last as? (UIAction) -> Void { action._stubValues.set("UIAction.handler", handler) }
        case "UIKit.UIAlertAction.init(title:style:handler:)":
            if let action = Arguments.get(arguments, 0, UIAlertAction.self), let handler = arguments[3] as? (UIAlertAction) -> Void { action._stubValues.set("UIAlertAction.handler", handler) }
        case "UIKit.UIAlertController.addAction(_:)":
            if let alert = Arguments.get(arguments, 0, UIAlertController.self), let action = Arguments.get(arguments, 1, UIAlertAction.self) { MainActor.assumeIsolated { UIKitWindow.add(action, to: alert) } }
        case "UIKit.UIAlertController.addTextField(configurationHandler:)":
            if let alert = Arguments.get(arguments, 0, UIAlertController.self) {
                let configure = arguments[1] as? (UITextField) -> Void
                MainActor.assumeIsolated { UIKitWindow.addField(to: alert, configure) }
            }
        case "UIKit.UIViewController.removeFromParent()":
            if let child = Arguments.get(arguments, 0, UIViewController.self) { leave(child) }
        case "UIKit.UIViewController.loadViewIfNeeded()":
            if let controller = Arguments.get(arguments, 0, UIViewController.self) { _ = MainActor.assumeIsolated { controller.view } }
        case "UIKit.UIImage.init(systemName:)", "UIKit.UIImage.init(systemName:withConfiguration:)", "UIKit.UIImage.init(systemName:compatibleWith:)":
            if let image = Arguments.get(arguments, 0, UIImage.self), let name = Arguments.get(arguments, 1, String.self) {
                image._stubValues.set("UIImage.systemName", name)
            }
        case "UIKit.UIImage.init(named:)", "UIKit.UIImage.init(named:in:compatibleWith:)", "UIKit.UIImage.init(named:in:with:)":
            if let image = Arguments.get(arguments, 0, UIImage.self), let name = Arguments.get(arguments, 1, String.self) {
                image._stubValues.set("UIImage.named", name)
                if let bundle = Arguments.get(arguments, 2, Bundle.self) { image._stubValues.set("motu.bundle", bundle) }
            }
        case "UIKit.UIImage.init(contentsOfFile:)":
            if let image = Arguments.get(arguments, 0, UIImage.self), let path = Arguments.get(arguments, 1, String.self) {
                image._stubValues.set("UIImage.named", path)
            }
        case "UIKit.UIImage.init(data:)", "UIKit.UIImage.init(data:scale:)":
            // Kept as a file, which is what SwiftUI's images are drawn from; the same data is the same file.
            if let image = Arguments.get(arguments, 0, UIImage.self), let data = Arguments.get(arguments, 1, Data.self), !data.isEmpty {
                let hash = data.reduce(into: UInt64(14_695_981_039_346_656_037)) { $0 = ($0 ^ UInt64($1)) &* 1_099_511_628_211 }
                let file = FileManager.default.temporaryDirectory.appendingPathComponent("motu-image-\(String(hash, radix: 16)).\(data.first == 0x89 ? "png" : "jpg")")
                if !FileManager.default.fileExists(atPath: file.path) { try? data.write(to: file, options: .atomic) }
                image._stubValues.set("UIImage.named", file.path)
            }
        case "UIKit.UIImage.init(cgImage:)", "UIKit.UIImage.init(cgImage:scale:orientation:)":
            if let image = Arguments.get(arguments, 0, UIImage.self), let file = Arguments.get(arguments, 1, CGImage.self).flatMap(BitmapFile.of) {
                image._stubValues.set("UIImage.named", file.name)
                if let scale = Arguments.get(arguments, 2, CGFloat.self), scale > 0 { image._stubValues.set("UIImage.scale", scale) }
            }
        case "UIKit.UIColor.init(red:green:blue:alpha:)":
            if let color = Arguments.get(arguments, 0, UIColor.self) {
                color._stubValues.set("UIColor.rgba", (1...4).map { Double(Arguments.get(arguments, $0, CGFloat.self) ?? 0) })
            }
        case "UIKit.UIColor.init(dynamicProvider:)":
            if let color = Arguments.get(arguments, 0, UIColor.self), let provider = arguments.last as? (UITraitCollection) -> UIColor {
                color._stubValues.set("UIColor.dynamic", provider)
            }
        case "UIKit.UIColor.init(white:alpha:)":
            if let color = Arguments.get(arguments, 0, UIColor.self) {
                let w = Double(Arguments.get(arguments, 1, CGFloat.self) ?? 0), a = Double(Arguments.get(arguments, 2, CGFloat.self) ?? 1)
                color._stubValues.set("UIColor.rgba", [w, w, w, a])
            }
        case "UIKit.UIColor.init(named:)", "UIKit.UIColor.init(named:in:compatibleWith:)":
            if let color = Arguments.get(arguments, 0, UIColor.self), let name = Arguments.get(arguments, 1, String.self) {
                color._stubValues.set("UIColor.named", name)
            }
        case "UIKit.UIActivityViewController.init(activityItems:applicationActivities:)":
            Arguments.get(arguments, 0, UIActivityViewController.self)?._stubValues.set("UIActivityViewController.items", Arguments.get(arguments, 1, [Any].self) ?? [])
        case "UIKit.UIDocumentPickerViewController.init(documentTypes:in:)":
            Arguments.get(arguments, 0, UIDocumentPickerViewController.self)?._stubValues.set("UIDocumentPickerViewController.types", Arguments.get(arguments, 1, [String].self) ?? [])
        case "UIKit.UIDocumentPickerViewController.init(forExporting:asCopy:)", "UIKit.UIDocumentPickerViewController.init(forExporting:)", "UIKit.UIDocumentPickerViewController.init(urls:in:)":
            Arguments.get(arguments, 0, UIDocumentPickerViewController.self)?._stubValues.set("UIDocumentPickerViewController.files", Arguments.get(arguments, 1, [URL].self) ?? [])
        case "UIKit.UIDocumentPickerViewController.init(url:in:)":
            Arguments.get(arguments, 0, UIDocumentPickerViewController.self)?._stubValues.set("UIDocumentPickerViewController.files", Arguments.get(arguments, 1, URL.self).map { [$0] } ?? [])
        case "UIKit.UIPasteboard.string=":
            let text = Arguments.get(arguments, 1, String.self)
            Knobs.set(["clipboard": text as Any])
            Witnesses.record("clipboard", text.map { "Copied “\($0)”" } ?? "Cleared the clipboard")
        case "UIKit.UISearchBar.setShowsCancelButton(_:animated:)":
            if let bar = Arguments.get(arguments, 0, UISearchBar.self), let shows = Arguments.get(arguments, 1, Bool.self) { MainActor.assumeIsolated { bar.showsCancelButton = shows } }
        case "UIKit.UIActivityIndicatorView.startAnimating()":
            Arguments.get(arguments, 0, UIActivityIndicatorView.self)?._stubValues.set("UIActivityIndicatorView.isAnimating", true)
        case "UIKit.UIActivityIndicatorView.stopAnimating()":
            Arguments.get(arguments, 0, UIActivityIndicatorView.self)?._stubValues.set("UIActivityIndicatorView.isAnimating", false)
        default:
            UIKitDrawing.call(symbol.dropFirst("UIKit.".count), arguments)
        }
    }
}

/// A data set of the app's catalogs (`<name>.dataset`), read from the catalog itself.
enum DataAsset {
    static func file(_ name: String) -> (data: Data, type: String?)? {
        let roots = (getenv("OPENSWIFTUI_ASSET_CATALOGS").map { String(cString: $0) } ?? "").split(separator: ":").map { URL(fileURLWithPath: String($0)) } + [Bundle.main.resourceURL].compactMap { $0 }
        let last = name.split(separator: "/").last.map(String.init) ?? name
        for root in roots {
            for case let url as URL in FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) ?? .init() where url.lastPathComponent == last + ".dataset" {
                guard let contents = try? Data(contentsOf: url.appendingPathComponent("Contents.json")),
                      let list = (try? JSONSerialization.jsonObject(with: contents)) as? [String: Any],
                      let entry = (list["data"] as? [[String: Any]])?.first(where: { $0["filename"] != nil }), let file = entry["filename"] as? String,
                      let data = try? Data(contentsOf: url.appendingPathComponent(file)) else { continue }
                return (data, entry["universal-type-identifier"] as? String)
            }
        }
        return nil
    }
}
extension NSDataAsset {
    /// None of this name: no asset.
    public convenience init?(name: NSDataAssetName) { self.init(name: name, bundle: .main) }
}
