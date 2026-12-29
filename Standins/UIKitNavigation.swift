// Point-Free's UIKitNavigation is half Objective-C (it swizzles UIKit), and what is built on it, the Composable
// Architecture, asks it for one class: a navigation controller driven by a path. An app in SwiftUI uses none of it.
@_exported import SwiftNavigation
@_exported import UIKit

/// Shows its root. A change of its path pushes nothing here.
open class NavigationStackController: UINavigationController {
    private var destinations: [ObjectIdentifier: (Any) -> UIViewController] = [:]
    public required init<Data: RandomAccessCollection & RangeReplaceableCollection>(navigationBarClass: AnyClass? = nil, toolbarClass: AnyClass? = nil, path: UIBinding<Data>, root: () -> UIViewController) where Data.Element: Hashable {
        super.init(navigationBarClass: navigationBarClass, toolbarClass: toolbarClass)
        viewControllers = [root()]
    }
    public required init(navigationBarClass: AnyClass? = nil, toolbarClass: AnyClass? = nil, path: UIBinding<UINavigationPath>, root: () -> UIViewController) {
        super.init(navigationBarClass: navigationBarClass, toolbarClass: toolbarClass)
        viewControllers = [root()]
    }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
}
extension UIViewController {
    public func navigationDestination<D: Hashable>(for data: D.Type, destination: @escaping (D) -> UIViewController) {}
}
extension UIAlertAction {
    /// A button's state as an alert's action.
    public convenience init<Action>(_ button: ButtonState<Action>, action handler: @escaping (Action?) -> Void = { (_: Never?) in }) {
        self.init(title: String(state: button.label), style: button.role.map { $0 == .cancel ? .cancel : .destructive } ?? .default) { _ in button.withAction(handler) }
    }
}
/// What pushes on a stack from anywhere: there is none here, and nothing is pushed.
@MainActor public struct UIPushAction: Sendable {
    public func callAsFunction<Element: Hashable>(value: Element, fileID: StaticString = #fileID, filePath: StaticString = #filePath, line: UInt = #line, column: UInt = #column) {}
}
extension UITraitCollection {
    @MainActor public var push: UIPushAction { UIPushAction() }
}
extension UIAlertController {
    /// An alert, and a sheet of choices, by their states.
    public convenience init<Action>(state: AlertState<Action>, handler: @escaping (Action?) -> Void = { (_: Never?) in }) {
        self.init(title: String(state: state.title), message: state.message.map { String(state: $0) }, preferredStyle: .alert)
        for button in state.buttons { addAction(UIAlertAction(button, action: handler)) }
        if state.buttons.isEmpty { addAction(UIAlertAction(title: "OK", style: .cancel)) }
    }
    public convenience init<Action>(state: ConfirmationDialogState<Action>, handler: @escaping (Action?) -> Void = { (_: Never?) in }) {
        let title = String(state: state.title)
        self.init(title: state.titleVisibility == .hidden || title.isEmpty ? nil : title, message: state.message.map { String(state: $0) }, preferredStyle: .actionSheet)
        for button in state.buttons { addAction(UIAlertAction(button, action: handler)) }
        if state.buttons.isEmpty { addAction(UIAlertAction(title: "OK", style: .cancel)) }
    }
}
