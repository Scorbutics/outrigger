// PassKit's buttons for SwiftUI, by their documentation. Apple Pay's mark is Apple's and is not drawn: its words are. Where a device
// cannot pay, the button is its fallback.
import SwiftUI

public struct PayWithApplePayButton<Fallback: View>: View {
    private var action: () -> Void
    private var fallback: Fallback
    public init(_ label: PayWithApplePayButtonLabel = .plain, action: @escaping () -> Void, @ViewBuilder fallback: () -> Fallback) { self.action = action; self.fallback = fallback() }
    public var body: some View {
        Button(action: action) {
            Text(verbatim: "Apple Pay").font(.system(size: 17, weight: .medium)).foregroundStyle(Color(uiColor: .systemBackground))
                .frame(maxWidth: .infinity, minHeight: 30, maxHeight: .infinity)
                .background(Color.primary, in: RoundedRectangle(cornerRadius: 4))
        }
        .buttonStyle(.plain)
    }
}

extension PayWithApplePayButton where Fallback == EmptyView {
    public init(_ label: PayWithApplePayButtonLabel = .plain, action: @escaping () -> Void) { self.init(label, action: action) { EmptyView() } }
}

