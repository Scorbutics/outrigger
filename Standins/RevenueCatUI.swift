// RevenueCat's paywalls, which are drawn from what its servers say: with none asked, a paywall has nothing to show but
// its close button, and none is put up by itself.
import RevenueCat
import Foundation
import SwiftUI

public struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    let closes: Bool
    public init(displayCloseButton: Bool = false) { closes = displayCloseButton }
    public init(offering: Offering, displayCloseButton: Bool = false) { closes = displayCloseButton }
    public var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.clear
            if closes { Button { dismiss() } label: { Image(systemName: "xmark") }.padding() }
        }
    }
}
public struct PaywallFooterView: View { public init() {}; public init(offering: Offering) {}; public var body: some View { EmptyView() } }
public struct CustomerCenterView: View { public init() {}; public var body: some View { Color.clear } }
public enum PaywallPresentationMode: Sendable { case sheet, fullScreen; public static let `default` = PaywallPresentationMode.sheet }
public typealias PurchaseOrRestoreCompletedHandler = @MainActor @Sendable (CustomerInfo) -> Void
public typealias PurchaseCompletedHandler = @MainActor @Sendable (StoreTransaction?, CustomerInfo) -> Void

extension View {
    public func presentPaywallIfNeeded(requiredEntitlementIdentifier: String, offering: Offering? = nil, presentationMode: PaywallPresentationMode = .default, purchaseStarted: (@MainActor @Sendable () -> Void)? = nil, purchaseCompleted: PurchaseOrRestoreCompletedHandler? = nil,
                                       purchaseCancelled: (@MainActor @Sendable () -> Void)? = nil, restoreCompleted: PurchaseOrRestoreCompletedHandler? = nil, onDismiss: (() -> Void)? = nil) -> some View { self }
    public func presentPaywallIfNeeded(offering: Offering? = nil, presentationMode: PaywallPresentationMode = .default, shouldDisplay: @escaping @Sendable (CustomerInfo) -> Bool, purchaseCompleted: PurchaseOrRestoreCompletedHandler? = nil, restoreCompleted: PurchaseOrRestoreCompletedHandler? = nil, onDismiss: (() -> Void)? = nil) -> some View { self }
    public func paywallFooter(condensed: Bool = false, purchaseCompleted: PurchaseOrRestoreCompletedHandler? = nil, restoreCompleted: PurchaseOrRestoreCompletedHandler? = nil) -> some View { self }
    public func onPurchaseStarted(_ handler: @escaping @MainActor @Sendable (Package) -> Void) -> some View { self }
    public func onPurchaseCompleted(_ handler: @escaping PurchaseOrRestoreCompletedHandler) -> some View { self }
    @_disfavoredOverload public func onPurchaseCompleted(_ handler: @escaping PurchaseCompletedHandler) -> some View { self }
    public func onPurchaseCancelled(_ handler: @escaping @MainActor @Sendable () -> Void) -> some View { self }
    public func onPurchaseFailure(_ handler: @escaping @MainActor @Sendable (NSError) -> Void) -> some View { self }
    public func onRestoreStarted(_ handler: @escaping @MainActor @Sendable () -> Void) -> some View { self }
    public func onRestoreCompleted(_ handler: @escaping PurchaseOrRestoreCompletedHandler) -> some View { self }
    public func onRestoreFailure(_ handler: @escaping @MainActor @Sendable (NSError) -> Void) -> some View { self }
    public func onRequestedDismissal(_ action: (() -> Void)? = nil) -> some View { self }
    public func presentCustomerCenter(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil) -> some View { sheet(isPresented: isPresented, onDismiss: onDismiss) { CustomerCenterView() } }
}
