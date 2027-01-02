// MapKit's geocoding requests and a place's address (iOS 26), by their public documentation. No service finds an address here: a
// request fails as one does with no network.
import AppleStubs
import CoreLocation
import Foundation

open class MKAddress: NSObject, @unchecked Sendable {
    public let fullAddress: String
    public let shortAddress: String?
    public init?(fullAddress: String, shortAddress: String?) { self.fullAddress = fullAddress; self.shortAddress = shortAddress }
}

open class MKReverseGeocodingRequest: NSObject, @unchecked Sendable {
    public let location: CLLocation
    open var preferredLocale: Locale?
    public private(set) var isCancelled = false
    public private(set) var isLoading = false
    public init?(location: CLLocation) { self.location = location }
    public var mapItems: [MKMapItem] { get async throws { throw MKError(.serverFailure) } }
    open func getMapItems(completionHandler: @escaping @Sendable ([MKMapItem]?, (any Error)?) -> Void) { completionHandler(nil, MKError(.serverFailure)) }
    open func cancel() { isCancelled = true }
}

open class MKGeocodingRequest: NSObject, @unchecked Sendable {
    public let addressString: String
    open var preferredLocale: Locale?
    public init?(addressString: String) { self.addressString = addressString }
    public var mapItems: [MKMapItem] { get async throws { throw MKError(.serverFailure) } }
    open func cancel() {}
}

extension MKMapItem {
    public convenience init(location: CLLocation, address: MKAddress?) {
        self.init(placemark: MKPlacemark(coordinate: location.coordinate))
        _stubValues.set("MKMapItem.address", address)
    }
    public var location: CLLocation { let at = placemark.coordinate; return CLLocation(latitude: at.latitude, longitude: at.longitude) }
    public var address: MKAddress? { _stubValues.stored("MKMapItem.address") as? MKAddress }
}
