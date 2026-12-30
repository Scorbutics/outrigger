// What a UIKit controller presents, drawn as SwiftUI draws its own: a UIAlertController as an alert or an
// action sheet, any controller of the app's (or one that hosts a SwiftUI view) as a sheet, sharing and the photo library
// among them (SystemSheets.swift). UIKit's other sheets are presented, and not drawn.
@_spi(Headless) import OpenSwiftUI
import UIKit

private final class UIKitPresentations: ObservableObject {
    @MainActor static let shared = UIKitPresentations()
    @Published var changes = 0
}

public struct UIKitPresenter<Content: View>: View {
    let controller: UIViewController
    let content: Content
    @ObservedObject private var presentations = UIKitPresentations.shared
    @Environment(\.horizontalSizeClass) private var sizeClass

    public init(controller: UIViewController, content: Content) {
        self.controller = controller
        self.content = content
        UIKitWindow.changed = { UIKitPresentations.shared.changes += 1 }
    }

    private var alert: UIAlertController? { controller.presentedViewController as? UIAlertController }
    private var sheet: UIViewController? {
        guard let shown = controller.presentedViewController, !(shown is UIAlertController) else { return nil }
        let system = String(reflecting: type(of: shown)).hasPrefix("UIKit.") && !(shown is UINavigationController) && !(shown is any MotuViewHosting) && shown.viewIfLoaded?.subviews.isEmpty != false
        return system ? nil : shown
    }
    /// Shown while it is presented; put away by SwiftUI, it is dismissed.
    private func shown(_ is: Bool) -> Binding<Bool> {
        Binding(get: { `is` }, set: { [controller] in if !$0, controller.presentedViewController != nil { UIKitWindow.putAway(controller) } })
    }

    public var body: some View {
        let alert = alert, asked = sheet
        let point = asked.flatMap { UIKitWindow.popover(of: $0, isCompact: sizeClass != .regular) }
        let sheet = point == nil ? asked : nil
        content
            .background {
                if let asked, let point {
                    // Its source is said of the window: what it points at is there, from where this content starts.
                    GeometryReader { place in Color.clear.frame(width: point.width, height: point.height).popover(isPresented: shown(true)) {
                        AnyView(UIKitPresenter<UIKitPresented>(controller: asked, content: UIKitPresented(controller: asked))).frame(width: Self.said(asked.preferredContentSize.width), height: Self.said(asked.preferredContentSize.height)).presentationCompactAdaptation(.popover)
                    }.offset(x: point.minX - place.frame(in: .global).minX, y: point.minY - place.frame(in: .global).minY) }
                }
            }
            .alert(alert?.title ?? "", isPresented: shown(alert?.preferredStyle == .alert)) { buttons(alert) } message: { if let message = alert?.message { Text(message) } }
            .confirmationDialog(alert?.title ?? "", isPresented: shown(alert?.preferredStyle == .actionSheet), titleVisibility: alert?.title == nil ? .hidden : .visible) { buttons(alert) } message: { if let message = alert?.message { Text(message) } }
            .sheet(isPresented: shown(sheet != nil)) { if let sheet { AnyView(UIKitPresenter<UIKitPresented>(controller: sheet, content: UIKitPresented(controller: sheet))).presentationDetents(sheet is UIActivityViewController ? [.height(_HeadlessActivitySheet.height)] : [.large]) } }
    }

    private static func said(_ length: CGFloat) -> CGFloat? { length > 0 ? length : nil }

    @ViewBuilder private func buttons(_ alert: UIAlertController?) -> some View {
        ForEach(Array((alert?.textFields ?? []).enumerated()), id: \.offset) { _, field in
            TextField(field.placeholder ?? "", text: Binding(get: { field.text ?? "" }, set: { field.text = $0 }))
                // Smaller than SwiftUI's own (the recording of TrelloClone: 17.33 tall where SwiftUI's is 21).
                .font(.system(size: 13))
        }
        ForEach(Array((alert?.actions ?? []).enumerated()), id: \.offset) { _, action in
            Button(role: action.style == .cancel ? .cancel : action.style == .destructive ? .destructive : nil) {
                // It is gone when its handler runs, which may present another.
                if let controller = alert?.presentingViewController { UIKitWindow.dismiss(controller) }
                (action._stubValues.stored("UIAlertAction.handler") as? (UIAlertAction) -> Void)?(action)
            } label: { Text(action.title ?? "") }
        }
    }
}

public struct UIKitPresented: UIViewControllerRepresentable {
    let controller: UIViewController
    public func makeUIViewController(context: Context) -> UIViewController { controller }
    public func updateUIViewController(_ controller: UIViewController, context: Context) {}
}
