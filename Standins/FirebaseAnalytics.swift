// Google Analytics for Firebase by its public documentation (FirebaseCore.swift says why): counting nothing.
@_exported import FirebaseCore
import Foundation

public final class Analytics: NSObject {
    public class func logEvent(_ name: String, parameters: [String: Any]?) {}
    public class func setUserProperty(_ value: String?, forName name: String) {}
    public class func setUserID(_ id: String?) {}
    public class func setAnalyticsCollectionEnabled(_ on: Bool) {}
    public class func setDefaultEventParameters(_ p: [String: Any]?) {}
    public class func resetAnalyticsData() {}
    public class func appInstanceID() -> String? { nil }
}
public let AnalyticsEventScreenView = "screen_view", AnalyticsEventLogin = "login", AnalyticsEventSignUp = "sign_up", AnalyticsEventSelectContent = "select_content", AnalyticsEventSelectItem = "select_item", AnalyticsEventShare = "share", AnalyticsEventSearch = "search", AnalyticsEventPurchase = "purchase", AnalyticsEventAppOpen = "app_open", AnalyticsEventTutorialBegin = "tutorial_begin", AnalyticsEventTutorialComplete = "tutorial_complete"
public let AnalyticsParameterScreenName = "screen_name", AnalyticsParameterScreenClass = "screen_class", AnalyticsParameterItemID = "item_id", AnalyticsParameterItemName = "item_name", AnalyticsParameterContentType = "content_type", AnalyticsParameterContent = "content", AnalyticsParameterMethod = "method", AnalyticsParameterValue = "value", AnalyticsParameterCurrency = "currency", AnalyticsParameterSearchTerm = "search_term", AnalyticsParameterSuccess = "success", AnalyticsParameterIndex = "index"

// The rest of its names.
public let AnalyticsParameterAdFormat = "ad_format", AnalyticsParameterAdNetworkClickID = "aclid", AnalyticsParameterAdPlatform = "ad_platform", AnalyticsParameterAdSource = "ad_source", AnalyticsParameterAdUnitName = "ad_unit_name",
    AnalyticsParameterAffiliation = "affiliation", AnalyticsParameterCP1 = "cp1", AnalyticsParameterCampaign = "campaign", AnalyticsParameterCampaignID = "campaign_id", AnalyticsParameterCharacter = "character",
    AnalyticsParameterCoupon = "coupon", AnalyticsParameterCreativeFormat = "creative_format", AnalyticsParameterCreativeName = "creative_name", AnalyticsParameterCreativeSlot = "creative_slot", AnalyticsParameterDestination = "destination",
    AnalyticsParameterDiscount = "discount", AnalyticsParameterEndDate = "end_date", AnalyticsParameterExtendSession = "extend_session", AnalyticsParameterFlightNumber = "flight_number", AnalyticsParameterGroupID = "group_id",
    AnalyticsParameterItemBrand = "item_brand", AnalyticsParameterItemCategory = "item_category", AnalyticsParameterItemCategory2 = "item_category2", AnalyticsParameterItemCategory3 = "item_category3", AnalyticsParameterItemCategory4 = "item_category4",
    AnalyticsParameterItemCategory5 = "item_category5", AnalyticsParameterItemListID = "item_list_id", AnalyticsParameterItemListName = "item_list_name", AnalyticsParameterItemVariant = "item_variant", AnalyticsParameterItems = "items",
    AnalyticsParameterLevel = "level", AnalyticsParameterLevelName = "level_name", AnalyticsParameterLocation = "location", AnalyticsParameterLocationID = "location_id", AnalyticsParameterMarketingTactic = "marketing_tactic",
    AnalyticsParameterMedium = "medium", AnalyticsParameterNumberOfNights = "number_of_nights", AnalyticsParameterNumberOfPassengers = "number_of_passengers", AnalyticsParameterNumberOfRooms = "number_of_rooms", AnalyticsParameterOrigin = "origin",
    AnalyticsParameterPaymentType = "payment_type", AnalyticsParameterPrice = "price", AnalyticsParameterPromotionID = "promotion_id", AnalyticsParameterPromotionName = "promotion_name", AnalyticsParameterQuantity = "quantity",
    AnalyticsParameterScore = "score", AnalyticsParameterShipping = "shipping", AnalyticsParameterShippingTier = "shipping_tier", AnalyticsParameterSource = "source", AnalyticsParameterSourcePlatform = "source_platform",
    AnalyticsParameterStartDate = "start_date", AnalyticsParameterTax = "tax", AnalyticsParameterTerm = "term", AnalyticsParameterTransactionID = "transaction_id", AnalyticsParameterTravelClass = "travel_class",
    AnalyticsParameterVirtualCurrencyName = "virtual_currency_name", AnalyticsEventAdImpression = "ad_impression", AnalyticsEventAddPaymentInfo = "add_payment_info", AnalyticsEventAddShippingInfo = "add_shipping_info", AnalyticsEventAddToCart = "add_to_cart",
    AnalyticsEventAddToWishlist = "add_to_wishlist", AnalyticsEventBeginCheckout = "begin_checkout", AnalyticsEventCampaignDetails = "campaign_details", AnalyticsEventEarnVirtualCurrency = "earn_virtual_currency", AnalyticsEventGenerateLead = "generate_lead",
    AnalyticsEventJoinGroup = "join_group", AnalyticsEventLevelEnd = "level_end", AnalyticsEventLevelStart = "level_start", AnalyticsEventLevelUp = "level_up", AnalyticsEventPostScore = "post_score",
    AnalyticsEventRefund = "refund", AnalyticsEventRemoveFromCart = "remove_from_cart", AnalyticsEventSelectPromotion = "select_promotion", AnalyticsEventSpendVirtualCurrency = "spend_virtual_currency", AnalyticsEventUnlockAchievement = "unlock_achievement",
    AnalyticsEventViewCart = "view_cart", AnalyticsEventViewItem = "view_item", AnalyticsEventViewItemList = "view_item_list", AnalyticsEventViewPromotion = "view_promotion", AnalyticsEventViewSearchResults = "view_search_results"
