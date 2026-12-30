// A label's and a text view's text is one, plain or styled (UIKit's documentation of attributedText): the last set is
// what it has. noppefoxwolf/AttributedText stopped on a new text view's, which was nothing.
import AppleAdditions
import Foundation
import MotuCoreGraphics
import SwiftUI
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

    /// UIKit's documentation of `sizeThatFits(_:)`, `textContainerInset` and `lineFragmentPadding`.
    func testAskedForItsSizeATextIsAsHighAsItsLines() { MainActor.assumeIsolated {
        // The engine measures in an app; here, 8 points a letter, on as many lines of 20 as that takes.
        let measured = MotuText.size
        defer { MotuText.size = measured }
        MotuText.size = { text, room in
            let whole = CGFloat(text.length) * 8
            return whole <= room.width ? CGSize(width: whole, height: 20) : CGSize(width: room.width, height: 20 * (whole / room.width).rounded(.up))
        }
        let view = UITextView()
        view.font = .systemFont(ofSize: 17)
        view.text = "word word word word word word word word"
        let one = view.sizeThatFits(CGSize(width: 1000, height: 1000)), many = view.sizeThatFits(CGSize(width: 100, height: 1000))
        XCTAssertGreaterThan(one.height, 16)
        XCTAssertGreaterThan(many.height, one.height + 30)
        XCTAssertLessThanOrEqual(many.width, 100)
        view.textContainer.lineFragmentPadding = 0
        view.textContainerInset = .zero
        XCTAssertEqual(view.sizeThatFits(CGSize(width: 1000, height: 1000)), CGSize(width: one.width - 10, height: one.height - 16))

        let label = UILabel()
        XCTAssertEqual(label.sizeThatFits(CGSize(width: 100, height: 100)), .zero)
        label.text = view.text
        XCTAssertLessThan(label.sizeThatFits(CGSize(width: 100, height: 1000)).height, 30)
        label.numberOfLines = 0
        XCTAssertGreaterThan(label.sizeThatFits(CGSize(width: 100, height: 1000)).height, 50)
    } }

    func testUIKitsAttributesAreNamedThroughTheirScope() throws {
        var container = AttributeContainer()
        container.uiKit.font = UIFont.systemFont(ofSize: 21)
        container.uiKit.underlineStyle = NSUnderlineStyle(Text.LineStyle(pattern: .dash))
        XCTAssertEqual(container.uiKit.font?.pointSize, 21)
        XCTAssertEqual(container.uiKit.underlineStyle, [.single, .patternDash])
        XCTAssertNil(container.uiKit.kern)
        XCTAssertEqual(try NSAttributedString(markdown: "A **bold** word").string, "A bold word")
    }

    func testATranslationsMarkdownIsReadAndItsArgumentsIsNot() {
        MainActor.assumeIsolated { UIKitCanvas.start(nil) }
        let text = AttributedString(localized: "Find **\("a*b*") trails** by \(3)")
        XCTAssertEqual(String(text.characters), "Find a*b* trails by 3")
        XCTAssertEqual(text.runs.filter { $0.inlinePresentationIntent == .stronglyEmphasized }.map { String(text[$0.range].characters) }.joined(), "a*b* trails")
    }
}
