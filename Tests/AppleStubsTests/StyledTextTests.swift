// A label's and a text view's text is one, plain or styled (UIKit's documentation of attributedText): the last set is
// what it has. noppefoxwolf/AttributedText stopped on a new text view's, which was nothing.
import UIKit
import XCTest

final class StyledTextTests: XCTestCase {
    func testTheLastSetIsWhatItHas() { MainActor.assumeIsolated {
        let view = UITextView()
        XCTAssertEqual(view.attributedText?.string, "")
        view.attributedText = NSAttributedString(string: "styled")
        XCTAssertEqual(view.text, "styled")
        view.text = "plain"
        XCTAssertEqual(view.attributedText?.string, "plain")

        let label = UILabel()
        XCTAssertNil(label.attributedText)
        label.attributedText = NSAttributedString(string: "styled")
        XCTAssertEqual(label.text, "styled")
        label.attributedText = nil
        XCTAssertNil(label.text)
        label.text = "plain"
        XCTAssertEqual(label.attributedText?.string, "plain")
    } }
}
