// Highlightr runs a JavaScript highlighter, and there is no JavaScript here: code is shown in its font, in one colour.
import Foundation
import UIKit

public typealias RPColor = UIColor
public typealias RPFont = UIFont

open class Theme {
    public let theme: String
    public var lightTheme: String = ""
    public var codeFont: RPFont = .monospacedSystemFont(ofSize: 14, weight: .regular)
    public var boldCodeFont: RPFont = .monospacedSystemFont(ofSize: 14, weight: .bold)
    public var italicCodeFont: RPFont = .monospacedSystemFont(ofSize: 14, weight: .regular)
    public var themeBackgroundColor: RPColor = .clear
    init(themeString: String) { theme = themeString }

    open func setCodeFont(_ font: RPFont) {
        codeFont = font
        boldCodeFont = .monospacedSystemFont(ofSize: font.pointSize, weight: .bold)
        italicCodeFont = font
    }
}

open class Highlightr {
    open var theme: Theme! { didSet { themeChanged?(theme) } }
    open var themeChanged: ((Theme) -> Void)?
    open var ignoreIllegals = false

    public init?(highlightPath: String? = nil) { theme = Theme(themeString: "pojoaque") }

    @discardableResult
    open func setTheme(to name: String) -> Bool {
        let made = Theme(themeString: name)
        made.setCodeFont(theme.codeFont)
        theme = made
        return true
    }

    open func highlight(_ code: String, as languageName: String? = nil, fastRender: Bool = true) -> NSAttributedString? {
        NSAttributedString(string: code, attributes: [.font: theme.codeFont, .foregroundColor: UIColor.label])
    }
    open func availableThemes() -> [String] { ["pojoaque", "xcode", "github", "atom-one-dark", "atom-one-light"] }
    open func supportedLanguages() -> [String] { [] }
}

public protocol HighlightDelegate: AnyObject {
    func shouldHighlight(_ range: NSRange) -> Bool
    func didHighlight(_ range: NSRange, success: Bool)
}
extension HighlightDelegate {
    public func shouldHighlight(_ range: NSRange) -> Bool { true }
    public func didHighlight(_ range: NSRange, success: Bool) {}
}

open class CodeAttributedString: NSTextStorage {
    public private(set) var highlightr: Highlightr = Highlightr()!
    open var highlightDelegate: HighlightDelegate?
    open var language: String?

    public convenience init(highlightr: Highlightr) {
        self.init()
        self.highlightr = highlightr
    }
}
