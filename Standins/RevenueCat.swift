// RevenueCat, by the calls apps make of it: a customer who has bought nothing, and a shop with nothing on offer, as on
// a device whose store cannot be reached. Nothing leaves the process.
import Foundation
import StoreKit

public enum LogLevel: Int, Sendable, CustomStringConvertible {
    case verbose = 4, debug = 0, info = 1, warn = 2, error = 3
    public var description: String { "\(rawValue)" }
}
public enum VerificationResult: Int, Sendable { case notRequested = 0, verified = 1, failed = 2, verifiedOnDevice = 3; public var isVerified: Bool { self == .verified || self == .verifiedOnDevice } }
public enum Store: Int, Sendable { case appStore = 0, macAppStore, playStore, stripe, promotional, unknownStore, amazon, rcBilling, external, paddle, testStore }
public enum PeriodType: Int, Sendable { case normal = 0, intro = 1, trial = 2, prepaid = 3 }
public enum PurchaseOwnershipType: Int, Sendable { case purchased = 0, familyShared = 1, unknown = 2 }
public enum CacheFetchPolicy: Int, Sendable { case fromCacheOnly, fetchCurrent, notStaleCachedOrFetched, cachedOrFetched; public static let `default` = CacheFetchPolicy.cachedOrFetched }
public enum StoreKitVersion: Int, Sendable { case storeKit1 = 1, storeKit2 = 2; public static let `default` = StoreKitVersion.storeKit2 }
public enum PurchasesAreCompletedBy: Int, Sendable { case revenueCat, myApp }
public enum IntroEligibilityStatus: Int, Sendable { case unknown = 0, ineligible, eligible, noIntroOfferExists; public var isEligible: Bool { self == .eligible } }
public class IntroEligibility: NSObject, @unchecked Sendable { public let status = IntroEligibilityStatus.unknown }
public enum RefundRequestStatus: Int, Sendable { case userCancelled = 1, success, error }

public enum ErrorCode: Int, Error, CaseIterable, Sendable, LocalizedError {
    case unknownError = 0, purchaseCancelledError, storeProblemError, purchaseNotAllowedError, purchaseInvalidError, productNotAvailableForPurchaseError, productAlreadyPurchasedError, receiptAlreadyInUseError, invalidReceiptError, missingReceiptFileError, networkError, invalidCredentialsError, unexpectedBackendResponseError
    case invalidAppUserIdError = 14, operationAlreadyInProgressForProductError, unknownBackendError, invalidAppleSubscriptionKeyError, ineligibleError, insufficientPermissionsError, paymentPendingError, invalidSubscriberAttributesError, logOutAnonymousUserError, configurationError, unsupportedError, emptySubscriberAttributesError, productDiscountMissingIdentifierError
    case productDiscountMissingSubscriptionGroupIdentifierError = 28, customerInfoError, systemInfoError, beginRefundRequestError, productRequestTimedOut, apiEndpointBlockedError, invalidPromotionalOfferError, offlineConnectionError
    public var errorDescription: String? { self == .configurationError ? "There is an issue with your configuration." : "There was a problem with the store." }
}
public typealias PublicError = NSError
private let nothingOnOffer = ErrorCode.configurationError as NSError

// MARK: - What the customer has

public struct EntitlementInfo: Sendable, Identifiable {
    public let identifier: String, isActive: Bool, willRenew: Bool, periodType: PeriodType, latestPurchaseDate: Date?, originalPurchaseDate: Date?, expirationDate: Date?
    public let store: Store, productIdentifier: String, isSandbox: Bool, unsubscribeDetectedAt: Date?, billingIssueDetectedAt: Date?, ownershipType: PurchaseOwnershipType, verification: VerificationResult
    public var isActiveInCurrentEnvironment: Bool { isActive }
    public var isActiveInAnyEnvironment: Bool { isActive }
    public var id: String { identifier }
}
public struct EntitlementInfos: Sendable {
    public let all: [String: EntitlementInfo], verification: VerificationResult
    public subscript(key: String) -> EntitlementInfo? { all[key] }
    public var active: [String: EntitlementInfo] { all.filter { $0.value.isActive } }
    public var activeInCurrentEnvironment: [String: EntitlementInfo] { active }
    public var activeInAnyEnvironment: [String: EntitlementInfo] { active }
}
public struct NonSubscriptionTransaction: Sendable, Identifiable { public let productIdentifier: String, purchaseDate: Date, transactionIdentifier: String; public var id: String { transactionIdentifier } }
public class CustomerInfo: NSObject, @unchecked Sendable {
    public let entitlements = EntitlementInfos(all: [:], verification: .notRequested)
    public let activeSubscriptions = Set<String>(), allPurchasedProductIdentifiers = Set<String>(), nonSubscriptions = [NonSubscriptionTransaction]()
    public let latestExpirationDate: Date? = nil, originalPurchaseDate: Date? = nil, managementURL: URL? = nil, originalApplicationVersion: String? = nil
    public let requestDate = Date(), firstSeen = Date(), originalAppUserId: String
    init(_ user: String) { originalAppUserId = user }
    public func expirationDate(forProductIdentifier productIdentifier: String) -> Date? { nil }
    public func purchaseDate(forProductIdentifier productIdentifier: String) -> Date? { nil }
    public func expirationDate(forEntitlement entitlementIdentifier: String) -> Date? { nil }
    public func purchaseDate(forEntitlement entitlementIdentifier: String) -> Date? { nil }
}

// MARK: - What is on offer

public class SubscriptionPeriod: NSObject, @unchecked Sendable {
    public enum Unit: Int, Sendable { case day = 0, week, month, year }
    public let value: Int, unit: Unit
    public init(value: Int, unit: Unit) { self.value = value; self.unit = unit }
}
public class StoreProductDiscount: NSObject, @unchecked Sendable {
    public enum PaymentMode: Int, Sendable { case payAsYouGo = 0, payUpFront, freeTrial }
    public enum DiscountType: Int, Sendable { case introductory = 0, promotional, winBack }
    public let offerIdentifier: String?, currencyCode: String?, price: Decimal, localizedPriceString: String, paymentMode: PaymentMode, subscriptionPeriod: SubscriptionPeriod, numberOfPeriods: Int, type: DiscountType
    init(offerIdentifier: String?, currencyCode: String?, price: Decimal, localizedPriceString: String, paymentMode: PaymentMode, subscriptionPeriod: SubscriptionPeriod, numberOfPeriods: Int, type: DiscountType) {
        self.offerIdentifier = offerIdentifier; self.currencyCode = currencyCode; self.price = price; self.localizedPriceString = localizedPriceString
        self.paymentMode = paymentMode; self.subscriptionPeriod = subscriptionPeriod; self.numberOfPeriods = numberOfPeriods; self.type = type
    }
}
public class PromotionalOffer: NSObject, @unchecked Sendable { public let discount: StoreProductDiscount; init(discount: StoreProductDiscount) { self.discount = discount } }
public class StoreProduct: NSObject, @unchecked Sendable {
    public enum ProductType: Int, Sendable { case consumable, nonConsumable, nonRenewableSubscription, autoRenewableSubscription }
    public enum ProductCategory: Int, Sendable { case subscription, nonSubscription }
    public let productIdentifier: String, localizedTitle: String, localizedDescription: String, price: Decimal, currencyCode: String?, localizedPriceString: String, productType: ProductType
    public let subscriptionPeriod: SubscriptionPeriod?, introductoryDiscount: StoreProductDiscount?, subscriptionGroupIdentifier: String? = nil, discounts = [StoreProductDiscount](), isFamilyShareable = false
    public var productCategory: ProductCategory { subscriptionPeriod == nil ? .nonSubscription : .subscription }
    public var sk2Product: StoreKit.Product? { nil }
    public var priceFormatter: NumberFormatter? { let f = NumberFormatter(); f.numberStyle = .currency; if let currencyCode { f.currencyCode = currencyCode }; return f }
    public var pricePerWeek: NSDecimalNumber? { price(per: .week) }
    public var pricePerMonth: NSDecimalNumber? { price(per: .month) }
    public var pricePerYear: NSDecimalNumber? { price(per: .year) }
    public var localizedPricePerWeek: String? { pricePerWeek.flatMap { priceFormatter?.string(from: $0) } }
    public var localizedPricePerMonth: String? { pricePerMonth.flatMap { priceFormatter?.string(from: $0) } }
    public var localizedPricePerYear: String? { pricePerYear.flatMap { priceFormatter?.string(from: $0) } }
    private func price(per unit: SubscriptionPeriod.Unit) -> NSDecimalNumber? {
        let perYear: [SubscriptionPeriod.Unit: Decimal] = [.day: 365, .week: 52, .month: 12, .year: 1]
        guard let subscriptionPeriod, subscriptionPeriod.value > 0 else { return nil }
        return NSDecimalNumber(decimal: price * perYear[subscriptionPeriod.unit]! / Decimal(subscriptionPeriod.value) / perYear[unit]!)
    }
    init(_ test: TestStoreProduct) {
        productIdentifier = test.productIdentifier; localizedTitle = test.localizedTitle; localizedDescription = test.localizedDescription; price = test.price; currencyCode = test.currencyCode
        localizedPriceString = test.localizedPriceString; productType = test.productType; subscriptionPeriod = test.subscriptionPeriod; introductoryDiscount = test.introductoryDiscount
    }
}
/// A product an app makes for its previews.
public struct TestStoreProduct: Sendable {
    public var localizedTitle: String, price: Decimal, currencyCode: String?, localizedPriceString: String, productIdentifier: String, productType: StoreProduct.ProductType, localizedDescription: String
    public var subscriptionGroupIdentifier: String?, subscriptionPeriod: SubscriptionPeriod?, isFamilyShareable: Bool, introductoryDiscount: StoreProductDiscount?, discounts: [StoreProductDiscount]
    public init(localizedTitle: String, price: Decimal, currencyCode: String? = "USD", localizedPriceString: String, productIdentifier: String, productType: StoreProduct.ProductType, localizedDescription: String, subscriptionGroupIdentifier: String? = nil,
                subscriptionPeriod: SubscriptionPeriod? = nil, isFamilyShareable: Bool = false, introductoryDiscount: StoreProductDiscount? = nil, discounts: [StoreProductDiscount] = [], locale: Locale = .current) {
        self.localizedTitle = localizedTitle; self.price = price; self.currencyCode = currencyCode; self.localizedPriceString = localizedPriceString; self.productIdentifier = productIdentifier; self.productType = productType
        self.localizedDescription = localizedDescription; self.subscriptionGroupIdentifier = subscriptionGroupIdentifier; self.subscriptionPeriod = subscriptionPeriod; self.isFamilyShareable = isFamilyShareable
        self.introductoryDiscount = introductoryDiscount; self.discounts = discounts
    }
    public func toStoreProduct() -> StoreProduct { StoreProduct(self) }
}
public enum PackageType: Int, Sendable, CustomDebugStringConvertible {
    case unknown = -2, custom = -1, lifetime = 0, annual, sixMonth, threeMonth, twoMonth, monthly, weekly
    public var debugDescription: String { "\(rawValue)" }
}
public class Package: NSObject, Identifiable, @unchecked Sendable {
    public let identifier: String, packageType: PackageType, storeProduct: StoreProduct, offeringIdentifier: String
    public init(identifier: String, packageType: PackageType, storeProduct: StoreProduct, offeringIdentifier: String, webCheckoutUrl: URL? = nil) { self.identifier = identifier; self.packageType = packageType; self.storeProduct = storeProduct; self.offeringIdentifier = offeringIdentifier }
    public var id: String { identifier }
    public var localizedPriceString: String { storeProduct.localizedPriceString }
    public var localizedIntroductoryPriceString: String? { storeProduct.introductoryDiscount?.localizedPriceString }
}
public class Offering: NSObject, Identifiable, @unchecked Sendable {
    public let identifier: String, serverDescription: String, metadata: [String: Any], availablePackages: [Package]
    public init(identifier: String, serverDescription: String, metadata: [String: Any] = [:], availablePackages: [Package], webCheckoutUrl: URL? = nil) { self.identifier = identifier; self.serverDescription = serverDescription; self.metadata = metadata; self.availablePackages = availablePackages }
    public var id: String { identifier }
    private func first(_ type: PackageType) -> Package? { availablePackages.first { $0.packageType == type } }
    public var lifetime: Package? { first(.lifetime) }
    public var annual: Package? { first(.annual) }
    public var sixMonth: Package? { first(.sixMonth) }
    public var threeMonth: Package? { first(.threeMonth) }
    public var twoMonth: Package? { first(.twoMonth) }
    public var monthly: Package? { first(.monthly) }
    public var weekly: Package? { first(.weekly) }
    public func package(identifier: String?) -> Package? { availablePackages.first { $0.identifier == identifier } }
    public subscript(key: String) -> Package? { package(identifier: key) }
    public func getMetadataValue<T>(for key: String, default: T) -> T { metadata[key] as? T ?? `default` }
}
public class Offerings: NSObject, @unchecked Sendable {
    public let all: [String: Offering], current: Offering?
    init(all: [String: Offering] = [:], current: Offering? = nil) { self.all = all; self.current = current }
    public func offering(identifier: String?) -> Offering? { identifier.flatMap { all[$0] } }
    public subscript(key: String) -> Offering? { all[key] }
    public func currentOffering(forPlacement placementIdentifier: String) -> Offering? { current }
}
public class StoreTransaction: NSObject, @unchecked Sendable {
    public let productIdentifier = "", purchaseDate = Date(), transactionIdentifier = "", quantity = 1
    public var sk2Transaction: StoreKit.Transaction? { nil }
}
public typealias PurchaseResultData = (transaction: StoreTransaction?, customerInfo: CustomerInfo, userCancelled: Bool)
public typealias PurchaseCompletedBlock = @MainActor @Sendable (StoreTransaction?, CustomerInfo?, PublicError?, Bool) -> Void
public typealias StartPurchaseBlock = (@escaping PurchaseCompletedBlock) -> Void
public struct PurchaseParams: Sendable { public init() {} }
public struct Storefront: Sendable { public let countryCode: String, identifier: String }

// MARK: - The shop

public struct Configuration: Sendable {
    var userID: String?
    public static func builder(withAPIKey apiKey: String) -> Builder { Builder() }
    public class Builder {
        var made = Configuration()
        public func with(apiKey: String) -> Self { self }
        public func with(appUserID: String?) -> Self { made.userID = appUserID; return self }
        public func with(userDefaults: UserDefaults) -> Self { self }
        public func with(purchasesAreCompletedBy: PurchasesAreCompletedBy, storeKitVersion: StoreKitVersion) -> Self { self }
        public func with(storeKitVersion version: StoreKitVersion) -> Self { self }
        public func with(entitlementVerificationMode mode: EntitlementVerificationMode) -> Self { self }
        public func with(showStoreMessagesAutomatically: Bool) -> Self { self }
        public func with(networkTimeout: TimeInterval) -> Self { self }
        public func with(preferredUILocaleOverride: String?) -> Self { self }
        public func with(diagnosticsEnabled: Bool) -> Self { self }
        public func build() -> Configuration { made }
    }
    public enum EntitlementVerificationMode: Int, Sendable { case disabled, informational, enforced }
}
public protocol PurchasesDelegate: NSObjectProtocol {
    func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo)
    func purchases(_ purchases: Purchases, readyForPromotedProduct product: StoreProduct, purchase startPurchase: @escaping StartPurchaseBlock)
}
extension PurchasesDelegate {
    public func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {}
    public func purchases(_ purchases: Purchases, readyForPromotedProduct product: StoreProduct, purchase startPurchase: @escaping StartPurchaseBlock) {}
}
public class Attribution: NSObject, @unchecked Sendable {
    public func setAttributes(_ attributes: [String: String]) {}
    public func setEmail(_ email: String?) {}
    public func setDisplayName(_ displayName: String?) {}
    public func setPhoneNumber(_ phoneNumber: String?) {}
    public func setPushToken(_ pushToken: Data?) {}
    public func setPushTokenString(_ pushToken: String?) {}
    public func setMediaSource(_ mediaSource: String?) {}
    public func setCampaign(_ campaign: String?) {}
    public func setFirebaseAppInstanceID(_ firebaseAppInstanceID: String?) {}
    public func setMixpanelDistinctID(_ mixpanelDistinctID: String?) {}
    public func setPostHogUserID(_ postHogUserID: String?) {}
    public func setOnesignalID(_ onesignalID: String?) {}
    public func collectDeviceIdentifiers() {}
    public func enableAdServicesAttributionTokenCollection() {}
}

public class Purchases: NSObject, @unchecked Sendable {
    nonisolated(unsafe) private static var one: Purchases?
    nonisolated(unsafe) public static var logLevel = LogLevel.info
    nonisolated(unsafe) public static var logHandler: (LogLevel, String) -> Void = { _, _ in }
    nonisolated(unsafe) public static var verboseLogHandler: (LogLevel, String, String?, String?, UInt) -> Void = { _, _, _, _, _ in }
    nonisolated(unsafe) public static var proxyURL: URL?
    nonisolated(unsafe) public static var simulatesAskToBuyInSandbox = false
    public static var frameworkVersion: String { "5.0.0" }
    public static var isConfigured: Bool { one != nil }
    /// As RevenueCat's: asked for before it is configured, it stops the app.
    public static var shared: Purchases { one ?? { fatalError("Purchases has not been configured. Please call Purchases.configure()") }() }
    public static func canMakePayments() -> Bool { false }
    @discardableResult public static func configure(with configuration: Configuration) -> Purchases { let made = Purchases(configuration.userID); one = made; return made }
    @discardableResult public static func configure(with builder: Configuration.Builder) -> Purchases { configure(with: builder.build()) }
    @discardableResult public static func configure(withAPIKey apiKey: String) -> Purchases { configure(with: Configuration()) }
    @discardableResult public static func configure(withAPIKey apiKey: String, appUserID: String?) -> Purchases { configure(with: Configuration(userID: appUserID)) }
    @discardableResult public static func configure(withAPIKey apiKey: String, appUserID: String?, purchasesAreCompletedBy: PurchasesAreCompletedBy, storeKitVersion: StoreKitVersion) -> Purchases { configure(with: Configuration(userID: appUserID)) }

    private init(_ user: String?) { appUserID = user ?? Self.anonymous(); info = CustomerInfo(appUserID) }
    private static func anonymous() -> String { "$RCAnonymousID:" + UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased() }
    private var info: CustomerInfo
    public private(set) var appUserID: String
    public var isAnonymous: Bool { appUserID.hasPrefix("$RCAnonymousID:") }
    public var isSandbox: Bool { true }
    public weak var delegate: (any PurchasesDelegate)?
    public let attribution = Attribution()
    public var cachedCustomerInfo: CustomerInfo? { info }
    public var cachedOfferings: Offerings? { nil }
    public var storeFrontCountryCode: String? { nil }
    public var purchasesAreCompletedBy = PurchasesAreCompletedBy.revenueCat

    public func customerInfo() async throws -> CustomerInfo { info }
    public func customerInfo(fetchPolicy: CacheFetchPolicy) async throws -> CustomerInfo { info }
    public func syncPurchases() async throws -> CustomerInfo { info }
    public func restorePurchases() async throws -> CustomerInfo { info }
    public func offerings() async throws -> Offerings { throw nothingOnOffer }
    public func syncAttributesAndOfferingsIfNeeded() async throws -> Offerings? { nil }
    public func products(_ productIdentifiers: [String]) async -> [StoreProduct] { [] }
    /// Its current value first, as RevenueCat sends it, then none.
    public var customerInfoStream: AsyncStream<CustomerInfo> { AsyncStream { [info] in $0.yield(info) } }
    public func logIn(_ appUserID: String) async throws -> (customerInfo: CustomerInfo, created: Bool) { self.appUserID = appUserID; info = CustomerInfo(appUserID); return (info, false) }
    public func logOut() async throws -> CustomerInfo {
        guard !isAnonymous else { throw ErrorCode.logOutAnonymousUserError as NSError }
        appUserID = Self.anonymous(); info = CustomerInfo(appUserID); return info
    }
    public func purchase(product: StoreProduct) async throws -> PurchaseResultData { throw ErrorCode.storeProblemError as NSError }
    public func purchase(package: Package) async throws -> PurchaseResultData { throw ErrorCode.storeProblemError as NSError }
    public func purchase(product: StoreProduct, promotionalOffer: PromotionalOffer) async throws -> PurchaseResultData { throw ErrorCode.storeProblemError as NSError }
    public func purchase(package: Package, promotionalOffer: PromotionalOffer) async throws -> PurchaseResultData { throw ErrorCode.storeProblemError as NSError }
    public func promotionalOffer(forProductDiscount discount: StoreProductDiscount, product: StoreProduct) async throws -> PromotionalOffer { throw ErrorCode.storeProblemError as NSError }
    public func eligiblePromotionalOffers(forProduct product: StoreProduct) async -> [PromotionalOffer] { [] }
    public func checkTrialOrIntroDiscountEligibility(productIdentifiers: [String]) async -> [String: IntroEligibility] { Dictionary(uniqueKeysWithValues: Set(productIdentifiers).map { ($0, IntroEligibility()) }) }
    public func checkTrialOrIntroDiscountEligibility(packages: [Package]) async -> [Package: IntroEligibility] { Dictionary(uniqueKeysWithValues: Set(packages).map { ($0, IntroEligibility()) }) }
    public func checkTrialOrIntroDiscountEligibility(product: StoreProduct) async -> IntroEligibilityStatus { .unknown }
    public func recordPurchase(_ purchaseResult: StoreKit.Product.PurchaseResult) async throws -> StoreTransaction? { nil }
    public func showManageSubscriptions() async throws {}
    public func presentCodeRedemptionSheet() {}
    public func invalidateCustomerInfoCache() {}
    @MainActor public func beginRefundRequest(forProduct productID: String) async throws -> RefundRequestStatus { .error }
    @MainActor public func beginRefundRequest(forEntitlement entitlementID: String) async throws -> RefundRequestStatus { .error }
    @MainActor public func beginRefundRequestForActiveEntitlement() async throws -> RefundRequestStatus { .error }

    // The same, answered later on the main thread.
    private func later(_ answer: @escaping @MainActor @Sendable () -> Void) { Task { @MainActor in answer() } }
    public func getCustomerInfo(completion: @escaping @MainActor @Sendable (CustomerInfo?, PublicError?) -> Void) { later { [info] in completion(info, nil) } }
    public func getCustomerInfo(fetchPolicy: CacheFetchPolicy, completion: @escaping @MainActor @Sendable (CustomerInfo?, PublicError?) -> Void) { getCustomerInfo(completion: completion) }
    public func getOfferings(completion: @escaping @MainActor @Sendable (Offerings?, PublicError?) -> Void) { later { completion(nil, nothingOnOffer) } }
    public func getProducts(_ productIdentifiers: [String], completion: @escaping @MainActor @Sendable ([StoreProduct]) -> Void) { later { completion([]) } }
    public func restorePurchases(completion: (@MainActor @Sendable (CustomerInfo?, PublicError?) -> Void)? = nil) { later { [info] in completion?(info, nil) } }
    public func syncPurchases(completion: (@MainActor @Sendable (CustomerInfo?, PublicError?) -> Void)?) { restorePurchases(completion: completion) }
    public func purchase(package: Package, completion: @escaping PurchaseCompletedBlock) { later { [info] in completion(nil, info, ErrorCode.storeProblemError as NSError, false) } }
    public func purchase(product: StoreProduct, completion: @escaping PurchaseCompletedBlock) { later { [info] in completion(nil, info, ErrorCode.storeProblemError as NSError, false) } }
    public func logIn(_ appUserID: String, completion: @escaping @MainActor @Sendable (CustomerInfo?, Bool, PublicError?) -> Void) { self.appUserID = appUserID; info = CustomerInfo(appUserID); later { [info] in completion(info, false, nil) } }
    public func logOut(completion: (@MainActor @Sendable (CustomerInfo?, PublicError?) -> Void)?) {
        Task { @MainActor in do { completion?(try await logOut(), nil) } catch { completion?(nil, error as NSError) } }
    }
}
