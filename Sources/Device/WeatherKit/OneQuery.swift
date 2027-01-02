// One question at a time, which the kit's interface has beside the ones of two and more: answered as they are.
import CoreLocation
import AppleStubs

extension WeatherService {
    final public func weather<T>(for location: CLLocation, including dataSet: WeatherQuery<T>) async throws -> T {
        try Stub.attempt(Behaviour.value("WeatherKit.WeatherService.weather(for:including:)", [self, location, dataSet]), "WeatherKit.WeatherService.weather(for:including:)")
    }
}
