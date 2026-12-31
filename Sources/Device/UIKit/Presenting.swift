// The app's window and what its controllers present: an app of the SwiftUI life cycle has a window too,
// which UIKit code finds from UIApplication (its root controller presents alerts and sheets). SwiftUI's
// UIKitPresenter draws what is presented; a system sheet (a share sheet, a camera) is presented and not drawn.
import AppleStubs
import Foundation

/// The delegate of a scene whose app names none.
private final class SceneOwner: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
}

@MainActor public enum UIKitWindow {
    /// Called when a controller presents another, or dismisses it.
    public static var changed: () -> Void = {}

    /// A new window of the app's, with its scene: the one UIApplication answers with.
    @discardableResult public static func open(root: UIViewController = UIViewController(), scene: UIWindowScene = UIWindowScene(), window: UIWindow = UIWindow()) -> UIViewController {
        window.rootViewController = root
        window._stubValues.set("UIWindow.windowScene", scene as UIWindowScene?)
        window._stubValues.set("UIWindow.isKeyWindow", true)
        window._stubValues.set("UIView.safeAreaInsets", DeviceScreen.safeArea)
        scene._stubValues.set("UIWindowScene.windows", [window])
        scene._stubValues.set("UIWindowScene.keyWindow", window as UIWindow?)
        scene._stubValues.set("UIScene.activationState", UIScene.ActivationState.foregroundActive)
        // A scene of SwiftUI's own has a delegate too, which knows its window (SwiftUI-Side-Menu reads the safe area
        // through it: motu's ios-apps run 52938910073), until the app's takes its place.
        if scene._stubValues.stored("UIScene.delegate") == nil {
            let delegate = SceneOwner()
            delegate.window = window
            scene._stubValues.set("UIScene.delegate", delegate as (any UISceneDelegate)?)
        }
        let app = UIApplication.shared
        app._stubValues.set("UIApplication.windows", [window])
        app._stubValues.set("UIApplication.keyWindow", window as UIWindow?)
        app._stubValues.set("UIApplication.connectedScenes", Set<UIScene>([scene]))
        return root
    }

    /// From a controller inside another's view (one a SwiftUI page holds, a tab's, a navigation controller's), over the
    /// window's root, or what is presented over it already: as UIKit takes it up to who fills the window.
    static func present(_ shown: UIViewController, over asked: UIViewController, completion: (() -> Void)?) {
        guard asked.presentedViewController == nil else { return }
        var controller = asked
        if let root = root, asked !== root, presenting(asked) == nil {
            controller = root
            while let next = controller.presentedViewController {
                if next === shown { return }
                controller = next
            }
        }
        controller._stubValues.set("UIViewController.presentedViewController", shown as UIViewController?)
        // Both know what they present (`presentedViewController`: "by this view controller, or one of its ancestors").
        if asked !== controller {
            asked._stubValues.set("UIViewController.presentedViewController", shown as UIViewController?)
            shown._stubValues.set("UIViewController.askedBy", Weak(asked))
        }
        shown._stubValues.set("UIViewController.presenting", Weak(controller))
        changed()
        completion?()
    }

    /// The root of the window that shows.
    static var root: UIViewController? { UIApplication.shared.windows.first?.rootViewController }

    /// What it presents goes; it goes itself when it presents nothing.
    public static func dismiss(_ controller: UIViewController, completion: (() -> Void)? = nil) {
        let shown = controller.presentedViewController ?? (presenting(controller) != nil ? controller : nil)
        if let shown, let over = presenting(shown) {
            shown._stubValues.set("UIViewController.presenting", Weak<UIViewController>(nil))
            over._stubValues.set("UIViewController.presentedViewController", nil as UIViewController?)
            if let asked = (shown._stubValues.stored("UIViewController.askedBy") as? Weak<UIViewController>)?.object {
                asked._stubValues.set("UIViewController.presentedViewController", nil as UIViewController?)
            }
            changed()
        }
        completion?()
    }

    static func presenting(_ controller: UIViewController) -> UIViewController? {
        (controller._stubValues.stored("UIViewController.presenting") as? Weak<UIViewController>)?.object
    }

    /// The popover's where the app asked for a popover, the sheet's otherwise.
    static func presentation(of controller: UIViewController, popover: Bool) -> UIPresentationController? {
        let isPopover = controller.modalPresentationStyle == .popover
        if popover, !isPopover { return nil }
        if let kept = controller._stubValues.stored("motu.presentation") as? UIPresentationController, kept is UIPopoverPresentationController == isPopover { return kept }
        let made: UIPresentationController = isPopover ? UIPopoverPresentationController() : UISheetPresentationController()
        made._stubValues.set("UIPresentationController.presentedViewController", controller)
        controller._stubValues.set("motu.presentation", made)
        return made
    }

    /// Where a popover points, in the window; none where it is shown as a sheet, as an iPhone shows it unless its delegate says no.
    public static func popover(of controller: UIViewController, isCompact: Bool) -> CGRect? {
        guard controller.modalPresentationStyle == .popover, let popover = presentation(of: controller, popover: true) as? UIPopoverPresentationController else { return nil }
        if isCompact {
            guard let delegate = popover.delegate, delegate.adaptivePresentationStyle(for: popover, traitCollection: controller.traitCollection) == .none || delegate.adaptivePresentationStyle(for: popover) == .none else { return nil }
        }
        guard let view = popover.sourceView ?? popover.sourceItem as? UIView else { return nil }
        return view.convert(popover.sourceRect.isNull ? view.bounds : popover.sourceRect, to: nil)
    }

    /// Put away by a touch outside, or dragged down: its delegate may keep it, and is told.
    public static func putAway(_ controller: UIViewController) {
        guard let shown = controller.presentedViewController else { return }
        let presentation = presentation(of: shown, popover: false), delegate = presentation?.delegate
        if let presentation, let delegate {
            guard delegate.presentationControllerShouldDismiss(presentation) else { return delegate.presentationControllerDidAttemptToDismiss(presentation) }
            if let popover = presentation as? UIPopoverPresentationController, let own = delegate as? any UIPopoverPresentationControllerDelegate, !own.popoverPresentationControllerShouldDismissPopover(popover) { return }
            delegate.presentationControllerWillDismiss(presentation)
        }
        dismiss(controller)
        if let presentation { delegate?.presentationControllerDidDismiss(presentation) }
    }

    static func add(_ action: UIAlertAction, to alert: UIAlertController) { alert._stubValues.set("UIAlertController.actions", alert.actions + [action]) }

    static func addField(to alert: UIAlertController, _ configure: ((UITextField) -> Void)?) {
        let field = UITextField()
        alert._stubValues.set("UIAlertController.textFields", ((alert.textFields ?? []) + [field]) as [UITextField]?)
        configure?(field)
    }
}
