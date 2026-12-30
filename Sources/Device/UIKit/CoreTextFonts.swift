// UIKit's font is Core Text's on iOS: what makes one makes the other, and `import UIKit` brings Core Text's names.
import AppleAdditions
import Foundation
@_exported import MotuCoreText

/// A graphics font's, where UIKit's font is wanted (Splash returns it as one).
@_disfavoredOverload
public func CTFontCreateWithGraphicsFont(_ graphicsFont: CGFont, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ attributes: MotuCoreText.CTFontDescriptor?) -> UIFont {
    UIFont(name: graphicsFont.postScriptName.map { "\($0)" } ?? "", size: size) ?? .systemFont(ofSize: size)
}
