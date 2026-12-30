// What an app asks of the phone it is on, as iOS answered the same app (motu's fourth unseen batch, run 52649427181).
import UIKit
import XCTest

final class PhoneFactsTests: XCTestCase {
    func testAFontMetricsGivesTheSizeItIsAsked() { MainActor.assumeIsolated {
        // hcanfly/WeatherWithWidgets: every text was of size nought.
        XCTAssertEqual(UIFontMetrics.default.scaledValue(for: 72), 72)
        XCTAssertEqual(UIFontMetrics(forTextStyle: .body).scaledFont(for: .systemFont(ofSize: 20)).pointSize, 20)
        XCTAssertEqual(UIFontMetrics.default.scaledFont(for: .systemFont(ofSize: 20), maximumPointSize: 18).pointSize, 18)
    } }

    func testTheScreensFacts() { MainActor.assumeIsolated {
        XCTAssertEqual(UIDevice.current.name, "iPhone")
        XCTAssertEqual(UIScreen.main.traitCollection.displayGamut, .P3)
        XCTAssertEqual(UIScreen.main.maximumFramesPerSecond, 60)
    } }

    func testANavigationBarsTitleHasTheAppsFont() { MainActor.assumeIsolated {
        defer { UINavigationBar.appearance().largeTitleTextAttributes = nil }
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: UIFont.systemFont(ofSize: 31)]
        XCTAssertEqual(UINavigationBar.motuLook(atScrollEdge: true).largeTitleFont?.pointSize, 31)
        XCTAssertNil(UINavigationBar.motuLook(atScrollEdge: true).titleFont)
    } }
}
